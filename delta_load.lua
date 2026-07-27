-- DELTA MOBILE - cole tudo e Execute

local URLS = {
	"https://raw.githubusercontent.com/anarquiaTAB/jujutsu-supreme-bot/main/apex_pvp_ai.lua",
	"https://raw.githubusercontent.com/anarquiaTAB/jujutsu-supreme-bot/main/delta_load.lua",
}

local function httpGet(url)
	if game.HttpGet then return game:HttpGet(url) end
	if syn and syn.request then return syn.request({Url=url,Method="GET"}).Body end
	if request then return request({Url=url,Method="GET"}).Body end
	error("Sem HttpGet")
end

local CoreGui = game:GetService("CoreGui")
local parent = CoreGui
if type(gethui) == "function" then
	local ok, hui = pcall(gethui)
	if ok and hui then parent = hui end
end

local boot = Instance.new("ScreenGui")
boot.Name = "SupremeBotLoader"
boot.ResetOnSpawn = false
boot.IgnoreGuiInset = true
boot.DisplayOrder = 2147483647
if syn and syn.protect_gui then pcall(syn.protect_gui, boot) end
boot.Parent = parent

local lbl = Instance.new("TextLabel")
lbl.Size = UDim2.new(0.9, 0, 0, 70)
lbl.AnchorPoint = Vector2.new(0.5, 0.5)
lbl.Position = UDim2.new(0.5, 0, 0.3, 0)
lbl.BackgroundColor3 = Color3.fromRGB(10, 10, 20)
lbl.TextColor3 = Color3.fromRGB(100, 220, 255)
lbl.Font = Enum.Font.SourceSansBold
lbl.TextSize = 16
lbl.Text = "Supreme Bot: baixando..."
lbl.Parent = boot

local src, lastErr
for _, url in ipairs(URLS) do
	local ok, body = pcall(httpGet, url)
	if ok and type(body) == "string" and #body > 500 then
		src = body
		break
	end
	lastErr = body
end

if not src then
	lbl.Text = "ERRO download: " .. tostring(lastErr):sub(1, 80)
	return
end

lbl.Text = "Executando (" .. #src .. " bytes)..."

local fn, loadErr = loadstring(src)
if not fn and load then fn, loadErr = load(src) end
if not fn then
	lbl.Text = "ERRO load: " .. tostring(loadErr):sub(1, 80)
	return
end

local ok, runErr = pcall(fn)
if not ok then
	lbl.Text = "ERRO runtime: " .. tostring(runErr):sub(1, 80)
	print(runErr)
	return
end

lbl.Text = "Carregado! Veja SUPREME BOT"
task.delay(2, function() pcall(function() boot:Destroy() end) end)
