--[[
  Jujutsu Shenanigans - SUPREME Challenge Bot
  Delta Mobile / Private Server
]]

--------------------------------------------------------------------
-- 1) BOOTSTRAP GUI - aparece ANTES de qualquer outra coisa
--------------------------------------------------------------------
local Players    = game:GetService("Players")
local UIS        = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui    = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local Camera      = workspace.CurrentCamera

local GUI_NAME = "SupremeChallengeBot"

local function getGuiParent()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	if type(get_hidden_gui) == "function" then
		local ok, hui = pcall(get_hidden_gui)
		if ok and hui then return hui end
	end
	return CoreGui
end

local function protectInstance(inst)
	if syn and syn.protect_gui then
		pcall(syn.protect_gui, inst)
	elseif type(protectgui) == "function" then
		pcall(protectgui, inst)
	end
end

local function destroyOldGui()
	local parents = {}
	pcall(function()
		if type(gethui) == "function" then table.insert(parents, gethui()) end
	end)
	table.insert(parents, CoreGui)
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if pg then table.insert(parents, pg) end
	for _, p in ipairs(parents) do
		if p then
			local old = p:FindFirstChild(GUI_NAME)
			if old then old:Destroy() end
		end
	end
end

local function screenSize()
	if Camera and Camera.ViewportSize.Magnitude > 0 then
		return Camera.ViewportSize
	end
	return Vector2.new(360, 640)
end

local BootstrapGui, BootstrapLabel

local function showBootstrap(msg)
	destroyOldGui()
	local parent = getGuiParent()
	local gui = Instance.new("ScreenGui")
	gui.Name = GUI_NAME
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 2147483647
	gui.Enabled = true
	protectInstance(gui)
	gui.Parent = parent

	local box = Instance.new("Frame")
	box.Name = "Bootstrap"
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.new(0.5, 0, 0.5, 0)
	box.Size = UDim2.new(0.85, 0, 0, 80)
	box.BackgroundColor3 = Color3.fromRGB(10, 10, 18)
	box.BorderSizePixel = 0
	box.Parent = gui
	(function() local _i=Instance.new("UICorner"); _i.Parent=box; return _i end)().CornerRadius = UDim.new(0, 12)

	local stroke = (function() local _i=Instance.new("UIStroke"); _i.Parent=box; return _i end)()
	stroke.Color = Color3.fromRGB(80, 200, 255)
	stroke.Thickness = 2

	local lbl = Instance.new("TextLabel")
	lbl.Name = "Status"
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.SourceSansBold
	lbl.TextSize = 18
	lbl.TextColor3 = Color3.fromRGB(120, 230, 255)
	lbl.Text = msg or "SUPREME BOT carregando..."
	lbl.Parent = box

	BootstrapGui = gui
	BootstrapLabel = lbl
	print("[SupremeBot]", msg or "bootstrap")
	return gui
end

local function setBootstrap(msg)
	if BootstrapLabel then BootstrapLabel.Text = tostring(msg) end
	print("[SupremeBot]", msg)
end

showBootstrap("Iniciando Supreme Bot...")

--------------------------------------------------------------------
-- 2) SERVICES + CONFIG
--------------------------------------------------------------------
local VIM
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local Config = {
	Enabled        = false,
	Character      = "Gojo",
	Mode           = "Supreme",
	Difficulty     = "Tournament",
	Range          = 28,
	AttackRange    = 10,
	LockTargetName = nil,
	FaceTarget     = true,
	AutoApproach   = true,
	ParryEnabled   = true,
	DodgeEnabled   = true,
	BlockEnabled   = true,
	BackstabBlock  = true,
	GodDodge       = false,
	StatusText     = "OFF",
}

local DIFF = {
	Casual     = { react = 0.18, between = 1.0,  parryWindow = 0.22, missRate = 0.18 },
	Ranked     = { react = 0.09, between = 0.55, parryWindow = 0.14, missRate = 0.06 },
	Tournament = { react = 0.03, between = 0.28, parryWindow = 0.08, missRate = 0.0  },
}

local Keys = {
	M1 = Enum.UserInputType.MouseButton1,
	M2 = Enum.UserInputType.MouseButton2,
	Block = Enum.KeyCode.F, Dash = Enum.KeyCode.Q, Jump = Enum.KeyCode.Space,
	Skill1 = Enum.KeyCode.One, Skill2 = Enum.KeyCode.Two,
	Skill3 = Enum.KeyCode.Three, Skill4 = Enum.KeyCode.Four,
	Ultimate = Enum.KeyCode.R, Awaken = Enum.KeyCode.G,
	W = Enum.KeyCode.W, A = Enum.KeyCode.A, S = Enum.KeyCode.S, D = Enum.KeyCode.D,
}

local State = {
	Busy = false, Blocking = false, Dodging = false, ComboName = "-",
	LastSkillUse = { [1]=0,[2]=0,[3]=0,[4]=0, R=0, Awaken=0 },
	SkillCD = { [1]=8,[2]=10,[3]=7,[4]=12, R=6, Awaken=60 },
	LockedTarget = nil, LastDodge = 0, LastParry = 0, ComboIdx = 1,
}

local GuiRefs = {}

local function now() return tick() end

local function clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

local function notify(msg)
	Config.StatusText = tostring(msg)
	if GuiRefs.Status then GuiRefs.Status.Text = "Status: " .. Config.StatusText end
	warn("[SupremeBot] " .. tostring(msg))
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = "Supreme Bot", Text = tostring(msg), Duration = 2,
		})
	end)
end

local function getHRP(char)
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("HRP") or char.PrimaryPart
end

local function getHum(char) return char and char:FindFirstChildOfClass("Humanoid") end

local function alive(plr)
	local c = plr and plr.Character
	local h = getHum(c)
	return c and h and h.Health > 0
end

local function myChar() return LocalPlayer.Character end
local function myHRP() return getHRP(myChar()) end
local function myHum() return getHum(myChar()) end

--------------------------------------------------------------------
-- 3) INPUT
--------------------------------------------------------------------
local function keyDown(key)
	if VIM then pcall(function() VIM:SendKeyEvent(true, key, false, game) end) end
end
local function keyUp(key)
	if VIM then pcall(function() VIM:SendKeyEvent(false, key, false, game) end) end
end

local function pressKey(key, hold)
	hold = hold or 0.045
	if not VIM then return end
	if key == Keys.M1 or key == Keys.M2 then
		local btn = (key == Enum.UserInputType.MouseButton1) and 0 or 1
		pcall(function()
			VIM:SendMouseButtonEvent(0, 0, btn, true, game, 1)
			task.wait(hold)
			VIM:SendMouseButtonEvent(0, 0, btn, false, game, 1)
		end)
	else
		keyDown(key); task.wait(hold); keyUp(key)
	end
end

local function m1(n, gap)
	n = n or 1; gap = gap or 0.16
	for _ = 1, n do pressKey(Keys.M1, 0.035); task.wait(gap) end
end

local function dash(dir)
	dir = dir or "front"
	local map = { front=Keys.W, back=Keys.S, left=Keys.A, right=Keys.D,
		side = (math.random() < 0.5) and Keys.A or Keys.D }
	local move = map[dir] or Keys.W
	keyDown(move); pressKey(Keys.Dash, 0.04); task.wait(0.07); keyUp(move)
end

local function jump() pressKey(Keys.Jump, 0.04) end

local function downslam()
	jump(); task.wait(0.11)
	if not VIM then return end
	pcall(function()
		VIM:SendMouseButtonEvent(0,0,0,true,game,1); task.wait(0.18)
		VIM:SendMouseButtonEvent(0,0,0,false,game,1)
	end)
end

local function blockStart()
	if State.Blocking then return end
	State.Blocking = true; keyDown(Keys.Block)
end
local function blockStop()
	if not State.Blocking then return end
	State.Blocking = false; keyUp(Keys.Block)
end

local function skillReady(id)
	return (now() - (State.LastSkillUse[id] or 0)) >= (State.SkillCD[id] or 8)
end

local function useSkill(id, hold)
	if not skillReady(id) then return false end
	local map = { [1]=Keys.Skill1,[2]=Keys.Skill2,[3]=Keys.Skill3,[4]=Keys.Skill4,
		R=Keys.Ultimate, Awaken=Keys.Awaken }
	local k = map[id]; if not k then return false end
	pressKey(k, hold or 0.055); State.LastSkillUse[id] = now(); return true
end
local function trySkill(id, hold) return useSkill(id, hold) end

--------------------------------------------------------------------
-- 4) TARGETING
--------------------------------------------------------------------
local function findTarget()
	local hrp = myHRP(); if not hrp then return nil end
	if Config.LockTargetName then
		local p = Players:FindFirstChild(Config.LockTargetName)
		if p and p ~= LocalPlayer and alive(p) then return p end
	end
	if State.LockedTarget and State.LockedTarget.Parent and alive(State.LockedTarget) then
		local thrp = getHRP(State.LockedTarget.Character)
		if thrp and (thrp.Position - hrp.Position).Magnitude <= Config.Range * 1.8 then
			return State.LockedTarget
		end
	end
	local best, bestD = nil, Config.Range
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and alive(plr) then
			local thrp = getHRP(plr.Character)
			if thrp then
				local d = (thrp.Position - hrp.Position).Magnitude
				if d < bestD then bestD, best = d, plr end
			end
		end
	end
	return best
end

local function faceTarget(target)
	if not Config.FaceTarget or not target then return end
	local a, b = myHRP(), getHRP(target.Character)
	if not a or not b then return end
	pcall(function()
		a.CFrame = CFrame.new(a.Position, Vector3.new(b.Position.X, a.Position.Y, b.Position.Z))
	end)
end

local function distTo(target)
	local a, b = myHRP(), getHRP(target.Character)
	if not a or not b then return math.huge end
	return (a.Position - b.Position).Magnitude
end

local function approach(target)
	if not Config.AutoApproach then return end
	local hum, thrp = myHum(), getHRP(target.Character)
	if hum and thrp then pcall(function() hum:MoveTo(thrp.Position) end) end
end

local function teleportBehind(target)
	local a, b = myHRP(), getHRP(target.Character)
	if not a or not b then return end
	local behind = b.CFrame * CFrame.new(0, 0, 3.2)
	pcall(function() a.CFrame = CFrame.new(behind.Position, b.Position) end)
end

local function dashBehind(target)
	faceTarget(target); dash("front"); task.wait(0.05)
	pcall(function() teleportBehind(target) end); faceTarget(target)
end

--------------------------------------------------------------------
-- 5) OPPONENT READS + DEFENSE
--------------------------------------------------------------------
local function isBlocking(target)
	if not target or not target.Character then return false end
	local c = target.Character
	if c:GetAttribute("Blocking") or c:GetAttribute("IsBlocking") then return true end
	local hum = getHum(c)
	if hum and (hum:GetAttribute("Blocking") or hum:GetAttribute("Block")) then return true end
	for _, v in ipairs(c:GetDescendants()) do
		if v:IsA("BoolValue") and (v.Name:lower():find("block") or v.Name:lower():find("guard")) and v.Value then
			return true
		end
	end
	if hum then
		for _, t in ipairs(hum:GetPlayingAnimationTracks()) do
			local n = (t.Name or ""):lower()
			if n:find("block") or n:find("guard") or n:find("defend") then return true end
		end
	end
	return false
end

local function isAttacking(target)
	if not target or not target.Character then return false end
	local c = target.Character
	if c:GetAttribute("Attacking") or c:GetAttribute("IsAttacking") or c:GetAttribute("InCombat") then return true end
	local hum = getHum(c)
	if not hum then return false end
	for _, t in ipairs(hum:GetPlayingAnimationTracks()) do
		local n = (t.Name or ""):lower()
		if n:find("attack") or n:find("m1") or n:find("punch") or n:find("slash")
			or n:find("skill") or n:find("swing") or n:find("kick") or n:find("strike")
			or n:find("cleave") or n:find("dismantle") or n:find("blue") or n:find("red")
			or n:find("domain") or n:find("chant") or n:find("arrow") then return true end
	end
	return false
end

local function isHeavyAttack(target)
	local hum = getHum(target and target.Character)
	if not hum then return false end
	for _, t in ipairs(hum:GetPlayingAnimationTracks()) do
		local n = (t.Name or ""):lower()
		if n:find("ult") or n:find("domain") or n:find("awak") or n:find("heavy")
			or n:find("finisher") or n:find("shrine") then return true end
	end
	return false
end

local function isRagdolled(target)
	local c = target and target.Character
	if not c then return false end
	if c:GetAttribute("Ragdoll") or c:FindFirstChild("Ragdoll") then return true end
	local hum = getHum(c)
	return hum and hum:GetState() == Enum.HumanoidStateType.Physics
end

local function isAirborne(target)
	local hum = getHum(target and target.Character)
	if not hum then return false end
	local st = hum:GetState()
	return st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping
end

local function canDashDodge()
	return Config.DodgeEnabled and (now() - State.LastDodge) > 0.55 and not State.Dodging
end

local function doDashDodge()
	if not canDashDodge() then return false end
	State.Dodging = true; State.LastDodge = now(); blockStop()
	local dirs = { "left","right","back","side" }
	dash(dirs[math.random(1,#dirs)]); task.wait(0.08)
	if Config.Mode == "GodDodge" or Config.Difficulty == "Tournament" then
		if math.random() < 0.55 then dash(dirs[math.random(1,#dirs)]) end
	end
	State.Dodging = false; return true
end

local function doParry()
	if not Config.ParryEnabled or (now() - State.LastParry) < 0.7 then return false end
	State.LastParry = now()
	pressKey(Keys.Block, 0.07); task.wait(0.02)
	pcall(function() pressKey(Keys.M2, 0.04) end)
	return true
end

local function doBlockHold(seconds)
	if not Config.BlockEnabled then return false end
	blockStart(); task.wait(seconds or 0.35); blockStop(); return true
end

local function defendIncoming(target)
	if not target or not isAttacking(target) then return "none" end
	local d = DIFF[Config.Difficulty] or DIFF.Tournament
	if math.random() < (d.missRate or 0) then return "leave" end
	local forceGod = Config.Mode == "GodDodge" or Config.GodDodge
	local heavy = isHeavyAttack(target)
	if forceGod or Config.Mode == "Defense" or Config.Mode == "Supreme" then
		if doDashDodge() then notify("DODGE"); return "dodge" end
	end
	if not heavy and (Config.Mode == "Supreme" or Config.Mode == "Punish" or Config.Mode == "Balanced") then
		task.wait(d.parryWindow * 0.25)
		if doParry() then notify("PARRY"); return "parry" end
	end
	if Config.BlockEnabled and (forceGod or Config.Mode ~= "Aggro") then
		notify("BLOCK"); doBlockHold(heavy and 0.55 or 0.32); return "block"
	end
	return "leave"
end

--------------------------------------------------------------------
-- 6) COMBOS
--------------------------------------------------------------------
local GojoCombos, SukunaCombos = {}, {}
local function G(n,t,f) table.insert(GojoCombos,{name=n,tags=t,run=f}) end
local function S(n,t,f) table.insert(SukunaCombos,{name=n,tags=t,run=f}) end

G("Gojo BnB",{"full_kit","close","mid"},function()
	m1(3);trySkill(3);task.wait(0.3);dash("side");trySkill(4);task.wait(0.22);m1(2);trySkill(2)
end)
G("Blue Judas",{"full_kit","r_ready","mid","close"},function()
	m1(3);trySkill(3);task.wait(0.28);dash("side");trySkill(4);task.wait(0.2)
	trySkill(1);task.wait(0.15);trySkill("R");task.wait(0.12);trySkill(2)
end)
G("Long Chain",{"full_kit","r_ready","close"},function()
	m1(4);trySkill(1);task.wait(0.14);trySkill("R");trySkill(4);task.wait(0.22)
	m1(3);downslam();task.wait(0.15);trySkill(2);dash("front");m1(3);trySkill(3)
end)
G("Teleport Opener",{"r_ready","far","mid"},function()
	trySkill("R");task.wait(0.1);m1(3);trySkill(3);task.wait(0.25);trySkill(2)
end)
G("No S3",{"no_s3","close","mid"},function()
	m1(4);trySkill(4);task.wait(0.25);m1(2);if not trySkill(2) then m1(3) end
end)
G("No S2",{"no_s2","close","mid"},function()
	m1(3);trySkill(3);dash("side");trySkill(4);trySkill(1);trySkill("R");m1(3)
end)
G("All CD M1",{"all_skills_down","close","mid"},function()
	m1(4);dash("side");m1(3);downslam();m1(3);dash("front");m1(2)
end)
G("Block Backstab",{"enemy_block","close","mid"},function()
	dashBehind(findTarget() or State.LockedTarget);task.wait(0.08);m1(3)
	if not trySkill(3) then if not trySkill(4) then trySkill(2) end end;m1(2);trySkill(2)
end)
G("Air Confirm",{"enemy_air","close","mid"},function()
	jump();m1(2);if not trySkill(4) then trySkill(3) end;if not trySkill(2) then trySkill(1) end
end)
G("Close Mash",{"close"},function() m1(4);downslam();m1(2) end)
G("Enemy Low",{"enemy_low","close","mid"},function()
	m1(3);if not trySkill(2) then trySkill(4) end;trySkill(1);trySkill("R")
end)

S("Cleave BnB",{"full_kit","close","mid"},function()
	m1(3);trySkill(1);task.wait(0.22);dash("front");m1(3);downslam();trySkill(3)
end)
S("World Cutting",{"full_kit","r_ready","close","mid"},function()
	m1(3);trySkill(1);task.wait(0.18);trySkill("R");task.wait(0.3);trySkill("R")
end)
S("Fire Arrow",{"full_kit","r_ready","mid"},function()
	m1(3);trySkill(1);dash("front");m1(3);trySkill("R");task.wait(0.35);trySkill(4)
end)
S("Shrine",{"full_kit","r_ready","enemy_low"},function()
	m1(3);trySkill(1);trySkill(3);trySkill("R");task.wait(0.25);trySkill(4)
end)
S("No S1",{"no_s1","close","mid"},function()
	m1(4);if not trySkill(3) then trySkill(2) end;dash("front");m1(3);downslam()
end)
S("All CD M1",{"all_skills_down","close","mid"},function()
	m1(4);dash("side");m1(3);downslam();m1(3);dash("front");m1(2)
end)
S("Block Backstab",{"enemy_block","close","mid"},function()
	dashBehind(findTarget() or State.LockedTarget);m1(3);if not trySkill(1) then trySkill(3) end;m1(2)
end)
S("Close Mash",{"close"},function() m1(4);downslam();m1(3) end)
S("Enemy Low",{"enemy_low","close","mid"},function()
	m1(3);trySkill(1);trySkill("R");if not trySkill(4) then trySkill(3) end
end)

local function hasTag(tags, t)
	for _, x in ipairs(tags) do if x == t then return true end end
	return false
end

local function classify(target)
	local tags = {}
	local dist = distTo(target)
	local hum, thum = myHum(), getHum(target.Character)
	if dist <= 7 then table.insert(tags,"close")
	elseif dist <= 14 then table.insert(tags,"mid") else table.insert(tags,"far") end
	if isBlocking(target) then table.insert(tags,"enemy_block") end
	if isAirborne(target) then table.insert(tags,"enemy_air") end
	if isRagdolled(target) then table.insert(tags,"enemy_ragdoll") end
	local r = { s1=skillReady(1),s2=skillReady(2),s3=skillReady(3),s4=skillReady(4),
		r=skillReady("R"),aw=skillReady("Awaken") }
	if not (r.s1 or r.s2 or r.s3 or r.s4) then table.insert(tags,"all_skills_down") end
	if not r.s1 then table.insert(tags,"no_s1") end
	if not r.s2 then table.insert(tags,"no_s2") end
	if not r.s3 then table.insert(tags,"no_s3") end
	if not r.s4 then table.insert(tags,"no_s4") end
	if r.r then table.insert(tags,"r_ready") end
	if r.aw then table.insert(tags,"awaken_ready") end
	if r.s1 and r.s2 and r.s3 and r.s4 then table.insert(tags,"full_kit") end
	if hum and hum.Health/hum.MaxHealth < 0.35 then table.insert(tags,"low_hp") end
	if thum and thum.Health/thum.MaxHealth < 0.3 then table.insert(tags,"enemy_low") end
	return tags, r, dist
end

local function pool() return Config.Character == "Sukuna" and SukunaCombos or GojoCombos end

local function pickCombo(tags)
	local best, bestScore = nil, -1
	for _, c in ipairs(pool()) do
		local score = 0
		for _, t in ipairs(c.tags or {}) do if hasTag(tags,t) then score = score + 3 end end
		if hasTag(tags,"enemy_block") and c.name:lower():find("backstab") then score = score + 15 end
		if hasTag(tags,"all_skills_down") and c.name:lower():find("all") then score = score + 10 end
		if score > bestScore then bestScore, best = score, c end
	end
	return best or pool()[1]
end

local function offenseTick(target)
	if State.Busy or State.Dodging then return end
	local tags, _, dist = classify(target)
	if Config.BackstabBlock and hasTag(tags,"enemy_block") then
		State.Busy = true
		local c = pickCombo(tags); faceTarget(target); pcall(c.run)
		State.Busy = false
		task.wait((DIFF[Config.Difficulty] or DIFF.Tournament).between)
		return
	end
	if dist > Config.AttackRange then approach(target); if dist > Config.AttackRange+5 then dash("front") end; return end
	if Config.Mode == "GodDodge" then
		if isAttacking(target) then State.Busy=true; defendIncoming(target); State.Busy=false
		elseif math.random()<0.25 then State.Busy=true; m1(2); State.Busy=false end
		return
	end
	State.Busy = true
	task.wait((DIFF[Config.Difficulty] or DIFF.Tournament).react)
	local combo = pickCombo(tags)
	if GuiRefs.Combo then GuiRefs.Combo.Text = "Combo: " .. combo.name end
	faceTarget(target); pcall(combo.run)
	State.Busy = false; State.ComboIdx = State.ComboIdx + 1
	task.wait((DIFF[Config.Difficulty] or DIFF.Tournament).between)
end

local function defenseTick(target)
	if not target or not isAttacking(target) then return end
	if Config.Mode == "GodDodge" or Config.Mode == "Defense" or Config.Mode == "Supreme" then
		if not State.Dodging then defendIncoming(target) end
	end
end

--------------------------------------------------------------------
-- 7) FULL MOBILE GUI
--------------------------------------------------------------------
local function corner(inst, r)
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 8); c.Parent = inst
end

local function bindBtn(btn, fn)
	btn.Active = true
	btn.Selectable = true
	btn.AutoButtonColor = true
	btn.Activated:Connect(fn)
	btn.MouseButton1Click:Connect(fn)
end

local function buildFullGui()
	setBootstrap("Montando interface...")

	local scr = screenSize()
	local isMobile = UIS.TouchEnabled
	local panelW = clamp(math.floor(scr.X * 0.88), 240, 320)
	local panelH = clamp(math.floor(scr.Y * 0.72), 300, 480)

	destroyOldGui()
	local parent = getGuiParent()

	local gui = Instance.new("ScreenGui")
	gui.Name = GUI_NAME
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 2147483647
	gui.Enabled = true
	protectInstance(gui)
	gui.Parent = parent

	-- FAB minimizado (sempre visivel)
	local fab = Instance.new("TextButton")
	fab.Name = "FAB"
	fab.AnchorPoint = Vector2.new(1, 0.5)
	fab.Position = UDim2.new(1, -12, 0.5, 0)
	fab.Size = UDim2.new(0, 56, 0, 56)
	fab.BackgroundColor3 = Color3.fromRGB(20, 30, 50)
	fab.Text = "BOT"
	fab.Font = Enum.Font.SourceSansBold
	fab.TextSize = 16
	fab.TextColor3 = Color3.fromRGB(100, 220, 255)
	fab.Visible = false
	fab.ZIndex = 10
	fab.Parent = gui
	corner(fab, 28)
	(function() local _i=Instance.new("UIStroke"); _i.Parent=fab; return _i end)().Color = Color3.fromRGB(80, 200, 255)

	local frame = Instance.new("Frame")
	frame.Name = "Main"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.new(0.5, 0, 0.5, 0)
	frame.Size = UDim2.new(0, panelW, 0, panelH)
	frame.BackgroundColor3 = Color3.fromRGB(12, 12, 20)
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Parent = gui
	corner(frame, 14)
	(function() local _i=Instance.new("UIStroke"); _i.Parent=frame; return _i end)().Color = Color3.fromRGB(60, 60, 90)

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 42)
	header.BackgroundColor3 = Color3.fromRGB(22, 22, 34)
	header.BorderSizePixel = 0
	header.Parent = frame
	corner(header, 14)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -80, 1, 0)
	title.Position = UDim2.new(0, 10, 0, 0)
	title.BackgroundTransparency = 1
	title.Text = "SUPREME BOT"
	title.Font = Enum.Font.SourceSansBold
	title.TextSize = 17
	title.TextColor3 = Color3.fromRGB(100, 220, 255)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = header

	local minBtn = Instance.new("TextButton")
	minBtn.Size = UDim2.new(0, 34, 0, 34)
	minBtn.Position = UDim2.new(1, -42, 0.5, -17)
	minBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
	minBtn.Text = "-"
	minBtn.Font = Enum.Font.SourceSansBold
	minBtn.TextSize = 22
	minBtn.TextColor3 = Color3.new(1,1,1)
	minBtn.Parent = header
	corner(minBtn, 8)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -8, 1, -48)
	scroll.Position = UDim2.new(0, 4, 0, 46)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 5
	scroll.ScrollingEnabled = true
	scroll.CanvasSize = UDim2.new(0, 0, 0, 900)
	scroll.Parent = frame

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 16)
	end)

	local function mkLabel(text, order)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, 0, 0, 20)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.SourceSans
		l.TextSize = 13
		l.TextColor3 = Color3.fromRGB(190, 190, 210)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Text = text
		l.LayoutOrder = order
		l.Parent = scroll
		return l
	end

	local function mkBtn(text, color, order)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, 0, 0, 38)
		b.BackgroundColor3 = color
		b.TextColor3 = Color3.new(1,1,1)
		b.Font = Enum.Font.SourceSansBold
		b.TextSize = 14
		b.Text = text
		b.LayoutOrder = order
		b.Parent = scroll
		corner(b, 8)
		return b
	end

	GuiRefs.Status = mkLabel("Status: OFF", 1)
	GuiRefs.Target = mkLabel("Alvo: -", 2)
	GuiRefs.Combo  = mkLabel("Combo: -", 3)
	GuiRefs.Mode   = mkLabel("Mode: Supreme", 4)
	GuiRefs.Char   = mkLabel("Char: Gojo", 5)
	GuiRefs.Diff   = mkLabel("Diff: Tournament", 6)

	local toggle = mkBtn("LIGAR BOT", Color3.fromRGB(30, 120, 70), 10)
	bindBtn(toggle, function()
		Config.Enabled = not Config.Enabled
		toggle.Text = Config.Enabled and "DESLIGAR BOT" or "LIGAR BOT"
		toggle.BackgroundColor3 = Config.Enabled and Color3.fromRGB(140,40,50) or Color3.fromRGB(30,120,70)
		GuiRefs.Status.Text = "Status: " .. (Config.Enabled and "ON" or "OFF")
		notify(Config.Enabled and "BOT ON" or "BOT OFF")
	end)

	mkLabel("PERSONAGEM", 20)
	local gojoBtn = mkBtn("Gojo", Color3.fromRGB(40,90,160), 21)
	local sukuBtn = mkBtn("Sukuna", Color3.fromRGB(120,50,50), 22)
	bindBtn(gojoBtn, function() Config.Character="Gojo"; GuiRefs.Char.Text="Char: Gojo"; notify("Gojo") end)
	bindBtn(sukuBtn, function() Config.Character="Sukuna"; GuiRefs.Char.Text="Char: Sukuna"; notify("Sukuna") end)

	mkLabel("MODO", 30)
	for i, m in ipairs({"Supreme","GodDodge","Aggro","Defense","Punish","Balanced","M1Only"}) do
		local b = mkBtn(m, Color3.fromRGB(50,50,70), 30+i)
		bindBtn(b, function()
			Config.Mode = m; Config.GodDodge = (m=="GodDodge")
			GuiRefs.Mode.Text = "Mode: " .. m; notify(m)
		end)
	end

	mkLabel("DIFICULDADE", 50)
	for i, d in ipairs({"Casual","Ranked","Tournament"}) do
		local b = mkBtn(d, Color3.fromRGB(45,45,60), 50+i)
		bindBtn(b, function() Config.Difficulty=d; GuiRefs.Diff.Text="Diff: "..d; notify(d) end)
	end

	mkLabel("DEFESA", 60)
	local function tgl(btn, key, label)
		bindBtn(btn, function()
			Config[key] = not Config[key]
			btn.Text = label .. ": " .. (Config[key] and "ON" or "OFF")
			btn.BackgroundColor3 = Config[key] and Color3.fromRGB(35,90,55) or Color3.fromRGB(70,40,45)
		end)
	end
	local pBtn = mkBtn("Parry: ON", Color3.fromRGB(35,90,55), 61)
	local dBtn = mkBtn("Dodge: ON", Color3.fromRGB(35,90,55), 62)
	local bBtn = mkBtn("Block: ON", Color3.fromRGB(35,90,55), 63)
	local sBtn = mkBtn("Backstab: ON", Color3.fromRGB(35,90,55), 64)
	tgl(pBtn,"ParryEnabled","Parry"); tgl(dBtn,"DodgeEnabled","Dodge")
	tgl(bBtn,"BlockEnabled","Block"); tgl(sBtn,"BackstabBlock","Backstab")

	mkLabel("ALVO", 70)
	local lockBtn = mkBtn("Lock mais proximo", Color3.fromRGB(40,40,55), 71)
	bindBtn(lockBtn, function()
		local t = findTarget()
		if t then State.LockedTarget=t; Config.LockTargetName=t.Name
			GuiRefs.Target.Text="Alvo: "..t.Name; notify("Lock: "..t.Name)
		else notify("Ninguem perto") end
	end)
	local unlockBtn = mkBtn("Unlock alvo", Color3.fromRGB(40,40,55), 72)
	bindBtn(unlockBtn, function()
		State.LockedTarget=nil; Config.LockTargetName=nil; GuiRefs.Target.Text="Alvo: -"; notify("Unlock")
	end)

	mkLabel("Mobile OK | Delta | Private", 99)

	local function minimize()
		frame.Visible = false
		fab.Visible = true
	end
	local function restore()
		frame.Visible = true
		fab.Visible = false
	end
	bindBtn(minBtn, minimize)
	bindBtn(fab, restore)

	-- drag header (touch)
	local dragging, dragStart, startPos
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset+delta.X,
				startPos.Y.Scale, startPos.Y.Offset+delta.Y)
		end
	end)

	GuiRefs.Gui = gui
	BootstrapGui = nil
	BootstrapLabel = nil

	notify("GUI OK! " .. #GojoCombos .. " Gojo / " .. #SukunaCombos .. " Sukuna")
	print("[SupremeBot] GUI parent:", gui.Parent and gui.Parent:GetFullName())
	print("[SupremeBot] Screen:", scr.X, "x", scr.Y, "mobile:", isMobile)
	return gui
end

--------------------------------------------------------------------
-- 8) START
--------------------------------------------------------------------
local ok, err = xpcall(function()
	setBootstrap("Carregando combos...")
	task.wait(0.05)
	buildFullGui()

	task.spawn(function()
		while true do
			task.wait(0.04)
			if Config.Enabled then
				local target = findTarget()
				if target then
					State.LockedTarget = State.LockedTarget or target
					if GuiRefs.Target then GuiRefs.Target.Text = "Alvo: " .. target.Name end
					faceTarget(target)
					defenseTick(target)
					if not isAttacking(target) or Config.Mode=="Aggro" or Config.Mode=="Punish" then
						offenseTick(target)
					elseif Config.Mode=="Balanced" or Config.Mode=="Supreme" then
						local r = defendIncoming(target)
						if r=="parry" or r=="dodge" then task.wait(0.05); offenseTick(target) end
					end
				elseif GuiRefs.Target then
					GuiRefs.Target.Text = "Alvo: -"
				end
			else
				blockStop()
			end
		end
	end)

	-- watchdog: recria GUI se sumir
	RunService.Heartbeat:Connect(function()
		if not GuiRefs.Gui or not GuiRefs.Gui.Parent then
			pcall(buildFullGui)
		end
	end)

end, debug.traceback)

if not ok then
	warn("[SupremeBot] FATAL:", err)
	if BootstrapLabel then
		BootstrapLabel.Text = "ERRO: " .. tostring(err):sub(1, 120)
		BootstrapLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
	else
		showBootstrap("ERRO: " .. tostring(err):sub(1, 120))
	end
end
