-- Data-only reader for the table literals written by both archive formats.
local codec = {}

local function encode(value, out, depth, limit)
    local kind = type(value)
    if kind == "table" then
        out[#out + 1] = "{"
        if depth < limit then
            for key, entry in pairs(value) do
                if type(key) == "number" or type(key) == "string" then
                    out[#out + 1] = "["
                    encode(key, out, depth + 1, limit)
                    out[#out + 1] = "]="
                    encode(entry, out, depth + 1, limit)
                    out[#out + 1] = ","
                end
            end
        end
        out[#out + 1] = "}"
    elseif kind == "string" then
        out[#out + 1] = string.format("%q", value)
    elseif kind == "number" then
        out[#out + 1] = (value ~= value or math.abs(value) == math.huge)
            and "0" or string.format("%.17g", value)
    elseif kind == "boolean" then
        out[#out + 1] = tostring(value)
    else
        out[#out + 1] = "nil"
    end
end

function codec.encode_value(value, limit, depth)
    local out = {}
    encode(value, out, depth or 0, limit or math.huge)
    return table.concat(out)
end

function codec.encode(value)
    return "return " .. codec.encode_value(value) .. "\n"
end

-- Reuse encoded node values while producing an ordinary archive table.
function codec.encode_record(fields, nodes, limit)
    local out = {"return {"}
    for key, value in pairs(fields) do
        if key ~= "nodes" and (type(key) == "string" or type(key) == "number") then
            out[#out + 1] = "["
            encode(key, out, 1, limit or math.huge)
            out[#out + 1] = "]="
            encode(value, out, 1, limit or math.huge)
            out[#out + 1] = ","
        end
    end
    if nodes then
        out[#out + 1] = '["nodes"]={'
        out[#out + 1] = table.concat(nodes, ",")
        out[#out + 1] = "}"
    end
    out[#out + 1] = "}\n"
    return table.concat(out)
end

local escapes = {a = "\a", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t", v = "\v"}

function codec.decode(raw)
    if type(raw) ~= "string" then return nil end
    local function parse()
        local pos = assert(raw:match("^%s*return%s+()"), "missing return")
        local function take(char)
            pos = raw:match("^%s*()", pos)
            if raw:sub(pos, pos) ~= char then return false end
            pos = pos + 1
            return true
        end
        local function string_value()
            local quote = raw:sub(pos, pos)
            pos = pos + 1
            local parts = {}
            while true do
                local stop = assert(raw:find("[\\" .. quote .. "]", pos), "unclosed string")
                parts[#parts + 1] = raw:sub(pos, stop - 1)
                pos = stop + 1
                if raw:sub(stop, stop) == quote then return table.concat(parts) end
                local digits = raw:match("^%d%d?%d?", pos)
                if digits then
                    parts[#parts + 1] = string.char(tonumber(digits))
                    pos = pos + #digits
                else
                    local c = raw:sub(pos, pos)
                    parts[#parts + 1] = escapes[c] or c
                    pos = pos + 1
                end
            end
        end
        local function value(depth)
            assert(depth < 64, "excessive nesting")
            if take("{") then
                local result, index = {}, 1
                while not take("}") do
                    if take("[") then
                        local key = value(depth + 1)
                        assert(type(key) == "string" or type(key) == "number", "invalid key")
                        assert(take("]") and take("="), "invalid field")
                        result[key] = value(depth + 1)
                    else
                        result[index] = value(depth + 1)
                        index = index + 1
                    end
                    if not take(",") and not take(";") then
                        assert(take("}"), "missing delimiter")
                        break
                    end
                end
                return result
            end
            local c = raw:sub(pos, pos)
            if c == '"' or c == "'" then return string_value() end
            local token, next_pos = raw:match("^([%w+%.%-]+)()", pos)
            assert(token, "missing value")
            pos = next_pos
            if token == "nil" then return nil end
            if token == "true" then return true end
            if token == "false" then return false end
            return assert(tonumber(token), "invalid value")
        end
        local result = value(0)
        assert(raw:match("^%s*$", pos), "trailing data")
        return result
    end
    local ok, result = pcall(parse)
    if ok then return result end
    return nil, result
end

return codec
