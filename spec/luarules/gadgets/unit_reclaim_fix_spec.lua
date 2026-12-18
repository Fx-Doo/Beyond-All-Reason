---@diagnostic disable: undefined-field

local SpecEnv = VFS.Include("spec/support/spec_env.lua")

local GADGET_PATH = "luarules/gadgets/unit_reclaim_fix.lua"
local WRECK_DEF_ID = 1
local NON_RECLAIMABLE_DEF_ID = 2

local function loadGadget()
	local world = { reclaimLeft = 0.8 }
	local env = SpecEnv.new({
		gadget = {},
		gadgetHandler = {
			IsSyncedCode = function()
				return true
			end,
		},
		Game = { gameSpeed = 30 },
		UnitDefs = { [1] = { reclaimSpeed = 0 } },
		FeatureDefs = {
			[WRECK_DEF_ID] = { metal = 60, energy = 40, damage = 200, reclaimTime = 30 },
			[NON_RECLAIMABLE_DEF_ID] = { metal = 0, energy = 0, damage = 200, reclaimTime = 30 },
		},
		Spring = {
			GetModOptions = function()
				return {}
			end,
			GetFeatureResources = function()
				return 0, 60, 0, 40, world.reclaimLeft
			end,
			SetFeatureResources = function(_, metal, energy, _, reclaimLeft)
				world.metal = metal
				world.energy = energy
				world.reclaimLeft = reclaimLeft
			end,
		},
		GG = {
			AccumulateFeatureBuildStep = function() end,
		},
	})
	SpecEnv.include(env, GADGET_PATH)
	return env.gadget, world
end

describe("unit_reclaim_fix feature damage", function()
	it("removes the same fraction of reclaimable resources as health", function()
		local gadget, world = loadGadget()

		assert.equal(50, gadget:FeaturePreDamaged(10, WRECK_DEF_ID, nil, 50))
		assert.equal(33, world.metal)
		assert.equal(22, world.energy)
		assert.equal(0.55, world.reclaimLeft)

		world.reclaimLeft = 0.1
		assert.equal(50, gadget:FeaturePreDamaged(10, WRECK_DEF_ID, nil, 50))
		assert.equal(0, world.metal)
		assert.equal(0, world.energy)
		assert.equal(0, world.reclaimLeft)
	end)

	it("does not change resources of non-reclaimable features", function()
		local gadget, world = loadGadget()

		assert.equal(25, gadget:FeaturePreDamaged(10, NON_RECLAIMABLE_DEF_ID, nil, 25))
		assert.is_nil(world.metal)
		assert.is_nil(world.energy)
	end)
end)
