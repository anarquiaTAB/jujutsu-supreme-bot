-- ============================================================
-- DELTA MOBILE — cole TUDO e aperte Execute
-- ============================================================

local URLS = {
	"https://raw.githubusercontent.com/anarquiaTAB/jujutscript/main/scripts_lua/apex_pvp_ai.lua",
	"https://raw.githubusercontent.com/anarquiaTAB/jujutscript/refs/heads/main/scripts_lua/apex_pvp_ai.lua",
}

local function httpGet(url)
	if game.HttpGet then return game:HttpGet(url) end
	if syn and syn.request then
		local r = syn.request({Url=url, Method="GET"})
		return r and r.Body
	end
	if http and http.request then
		local r = http.request({Url=url, Method="GET"})
		return r and r.Body
	end
	if request then
		local r = request({Url=url, Method="GET"})
		return r and r.Body
	end
	error("Sem HttpGet")
end

-- GUI de erro/loading imediata (antes do script principal)
local CoreGui = game:GetService("CoreGui")
local parent = CoreGui
if typeof(gethui) == "function" then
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

local lbl = Instance.new("TextLabel", boot)
lbl.Size = UDim2.new(0.9,0,0,70)
lbl.AnchorPoint = Vector2.new(0.5,0.5)
lbl.Position = UDim2.fromScale(0.5,0.3)
lbl.BackgroundColor3 = Color3.fromRGB(10,10,20)
lbl.TextColor3 = Color3.fromRGB(100,220,255)
lbl.Font = Enum.Font.SourceSansBold
lbl.TextSize = 16
lbl.Text = "Supreme Bot: baixando..."
Instance.new("UICorner", lbl).CornerRadius = UDim.new(0,10)

local src, lastErr
for _, url in ipairs(URLS) do
	local ok, body = pcall(httpGet, url)
	if ok and type(body)=="string" and #body > 500 then src = body; break end
	lastErr = body
end

if not src then
	lbl.Text = "ERRO download: " .. tostring(lastErr):sub(1,80)
	warn(lbl.Text)
	return
end

lbl.Text = "Supreme Bot: executando (" .. #src .. " bytes)..."

local fn, loadErr = loadstring(src)
if not fn then
	lbl.Text = "ERRO loadstring: " .. tostring(loadErr):sub(1,80)
	warn(lbl.Text)
	return
end

local ok, runErr = pcall(fn)
if not ok then
	lbl.Text = "ERRO runtime: " .. tostring(runErr):sub(1,80)
	warn(lbl.Text)
	print(runErr)
	return
end

lbl.Text = "Supreme Bot carregado!"
task.delay(2, function() pcall(function() boot:Destroy() end) end)
print("[SupremeBot] OK - veja o painel central ou botao BOT na direita")
