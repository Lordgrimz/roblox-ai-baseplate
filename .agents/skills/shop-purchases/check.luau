--!strict
-- Lune executes the checked-out shop and service. Only the Roblox and package boundaries are local.
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local function loadModule(path: string, parent, services)
	return luau.load(fs.readFile(path), {
		debugName = path,
		environment = {
			script = { Parent = parent },
			require = function(module)
				return assert(module, "Unknown dependency in " .. path)
			end,
			game = {
				GetService = function(_, name: string)
					return assert(services[name], "Unexpected service " .. name)
				end,
			},
		},
	})()
end

local shared = { Types = loadModule("src/shared/Types.luau", {}, {}) }
local Shop = loadModule("src/shared/Shop.luau", shared, {})
shared.Shop = Shop
local config = loadModule("src/server/Config.luau", {}, {})

-- Drive the real PlayerAdded handler synchronously with a supplied in-memory profile.
local function signal()
	return {
		Connect = function(self, callback)
			self.fire = callback
			return {}
		end,
	}
end
local players = {
	PlayerAdded = signal(),
	PlayerRemoving = signal(),
	GetPlayers = function()
		return {}
	end,
}
local player = {
	UserId = 1,
	Parent = players,
	SetAttribute = function(self, name: string, value: number)
		assert(name == "Coins", "Unexpected replicated field")
		self.coins = value
	end,
}
local profile = {
	AddUserId = function() end,
	Reconcile = function() end,
	OnSessionEnd = signal(),
}
local services = {
	Players = players,
	ReplicatedStorage = {
		Shared = shared,
		Packages = {
			Trove = {
				new = function()
					return {
						Connect = function(_, event, callback)
							return event:Connect(callback)
						end,
					}
				end,
			},
		},
	},
	RunService = {
		IsStudio = function()
			return true
		end,
	},
	ServerStorage = {
		ServerPackages = {
			ProfileStore = {
				New = function()
					return { Mock = {
						StartSessionAsync = function()
							return profile
						end,
					} }
				end,
			},
		},
	},
}
local DataService = loadModule("src/server/Services/DataService.luau", { Parent = { Config = config } }, services)
DataService:Start()

local costs = { party_hat = 25, wooden_sword = 50, pet_rock = 150 }
assert(#Shop.items == 3, "Review catalog bounds")
for id, cost in costs do
	local item = Shop.getItem(id)
	assert(item and item.id == id and item.price == cost, "Review price and ID for " .. id)
	local result = DataService.purchase(player, item)
	assert(
		result.ok == false and result.reason == "DataNotLoaded" and player.coins == nil,
		"Accepted purchase before load"
	)
end

local function attempt(id: string)
	local thread = coroutine.create(DataService.purchase)
	local ok, result = coroutine.resume(thread, player, Shop.getItem(id))
	assert(ok, tostring(result))
	assert(coroutine.status(thread) == "dead", "Purchase yielded for " .. id)
	return result
end

local order = { "party_hat", "wooden_sword", "pet_rock" }
local function check(coins: number, mask: number, first: string, second: string)
	local owned = {}
	for bit, id in order do
		if bit32.btest(mask, 2 ^ (bit - 1)) then
			owned[id] = true
		end
	end
	profile.Data = { version = 1, coins = coins, inventory = table.clone(owned) }
	players.PlayerAdded.fire(player)
	local startingCoins = coins
	for _, id in { first, second } do
		local context = `start={startingCoins}, mask={mask}, requests={first}/{second}, now={id}`
		local reason = if owned[id] then "AlreadyOwned" elseif coins < costs[id] then "NotEnoughCoins" else nil
		local result = attempt(id)
		assert(
			result.ok == (reason == nil) and result.reason == reason,
			`{context}: wrong result, expected {reason or "success"}`
		)
		if not reason then
			coins -= costs[id]
			owned[id] = true
		end
		local data = profile.Data
		assert(
			data.coins == coins and player.coins == coins,
			`{context}: expected {coins}, saved {data.coins}, displayed {player.coins}`
		)
		for _, key in order do
			assert(data.inventory[key] == owned[key], `{context}: incorrect ownership of {key}`)
		end
		for key in data.inventory do
			assert(costs[key], `{context}: unknown grant {key}`)
		end
	end
end

local paths = 0
for coins = 0, 225 do
	for mask = 0, 7 do
		for _, first in order do
			for _, second in order do
				check(coins, mask, first, second)
				paths += 1
			end
		end
	end
end
print(`PASS: {paths} purchase pairs, {paths * 2} loaded requests and 3 pre-load refusals`)
