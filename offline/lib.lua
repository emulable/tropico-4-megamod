-- Stand-ins for the engine, for tests that run in tools/minilua.py without the game.
-- The game's own Lua files are loaded as they are wherever that is possible: GAME .. "construction.lua" and so on.
GAME = "../Packs/boot/persist/Game/Game/"
checks, wrong = 0, 0
function same(what, got, want)
	checks = checks + 1
	if got ~= want then wrong = wrong + 1 print("WRONG  " .. what .. ": got " .. tostring(got) .. ", expected " .. tostring(want)) end
end
function report(name) print(name .. ": " .. (checks - wrong) .. " of " .. checks .. " checks right") if wrong > 0 then error("wrong results") end end
local heard = {}
OnMsg = setmetatable({}, { __newindex = function(_, name, f) heard[name] = heard[name] or {} table.insert(heard[name], f) end })
function Msg(name, ...) for _, f in ipairs(heard[name] or {}) do f(...) end end
classdefs = {}
DefineClass = setmetatable({}, { __newindex = function(_, name, def) classdefs[name] = def rawset(_G, name, def) end })
function Min(a, b) return a < b and a or b end
function Max(a, b) return a > b and a or b end
function Clamp(x, a, b) return Min(Max(x, a), b) end
function abs(x) return x < 0 and -x or x end
function MulDivRound(a, b, c) local q = a * b / c return q + (a * b - q * c) * 2 / c end	-- (as in the game, which has 64 bits for a * b)
local P = {}
P.__index = P
function point(x, y, z) return setmetatable({ X = x, Y = y, Z = z }, P) end
P.__add = function(a, b) return point(a.X + b.X, a.Y + b.Y) end
P.__sub = function(a, b) return point(a.X - b.X, a.Y - b.Y) end
P.__mul = function(a, n) return point(a.X * n, a.Y * n) end
P.__div = function(a, n) return point(a.X / n, a.Y / n) end
function P:x() return self.X end
function P:y() return self.Y end
function P:z() return self.Z end
function P:xy() return self.X, self.Y end
function P:SetZ(z) return point(self.X, self.Y, z) end
function Translate(t) return t end
function RGB(r, g, b) return r * 65536 + g * 256 + b end
function RGBA(r, g, b) return RGB(r, g, b) end
function GameTime() return 0 end
function RealTime() return 0 end
function AsyncRand(n) return 0 end
function IsDeveloper() return false end
function CreateRealTimeThread() end
function GlobalGameTimeThread() end
slept = 0
function Sleep(t) slept = slept + t end
function DeleteThread() end
function GlobalVar(name, value) rawset(_G, name, value) end
function PrintedLines(f) local real, out = print, {} print = function(s) out[#out + 1] = s end f() print = real return out end
PersistableGlobals = {}
g_Classes = {}
const = { GameSpeeds = { 0, 1000, 2000, 4000 }, RoadMaxSlopeAngle = 1800, RoadMaxTiltAngle = 1200, PlaceMaxHeightDiversion = 300, PlaceMaxHeightDiversionPer = { Zoo = 600 } }
FirstLoad = true
