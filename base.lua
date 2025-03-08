sim=require'sim'

local hasFoundTarget = false
local humanCount = 0 -- Counter for number of humans found
local detectedHumans = {} -- Store already detected humans by handle
local detectedHumanPositions = {} -- Store already detected positions

function sysCall_init()
    closingJointHandles={-1,-1}
    closingJointHandles[1]=sim.getObjectHandle('Barrett_openCloseJoint')
    closingJointHandles[2]=sim.getObjectHandle('Barrett_openCloseJoint0')
    rotJointHandles={-1,-1}
    rotJointHandles[1]=sim.getObjectHandle('BarrettHand_jointA_0')
    rotJointHandles[2]=sim.getObjectHandle('BarrettHand_jointA_2')
    modelHandle=sim.getObjectHandle(sim.handle_self)
    
    closing = true
    targetDetectionSensor = sim.getObjectHandle('/Quadcopter/base/sensingNose_To_Detect')

    -- Set sensor color to blue initially
    sim.setObjectColor(targetDetectionSensor, 0, sim.colorcomponent_ambient_diffuse, {0, 0, 1})

    print("Searching for humans...")
end

function releaseObject()
    if closing then
        sim.setJointTargetForce(closingJointHandles[1], 10)
        sim.setJointTargetVelocity(closingJointHandles[1], 0.05)
        sim.setJointTargetForce(closingJointHandles[2], 10)
        sim.setJointTargetVelocity(closingJointHandles[2], 0.05)
        closing = false
    end
end

function spawnGoalDummy(position)
    humanCount = humanCount + 1 -- Increment human counter
    local dummyHandle = sim.createDummy(0.1)
    if dummyHandle ~= -1 then
        local floorZ = 0  -- Adjust if needed
        local adjustedPosition = {position[1], position[2], floorZ}

        sim.setObjectPosition(dummyHandle, -1, adjustedPosition)
        sim.setObjectAlias(dummyHandle, "GoalDummy" .. humanCount)

        -- ? Make dummy visible
        sim.setObjectInt32Param(dummyHandle, sim.objintparam_visibility_layer, 1)

        print(string.format("%d human(s) found. Dummy %d spawned at: %.3f, %.3f, %.3f", 
            humanCount, humanCount, adjustedPosition[1], adjustedPosition[2], adjustedPosition[3]))
    end
end

function isNewDetection(position)
    for _, prevPos in ipairs(detectedHumanPositions) do
        local dx = math.abs(prevPos[1] - position[1])
        local dy = math.abs(prevPos[2] - position[2])
        if dx < 0.2 and dy < 0.2 then -- Small threshold to ignore close detections
            return false
        end
    end
    return true
end

function sysCall_cleanup()
end

function sysCall_actuation()
    sim.setJointTargetPosition(rotJointHandles[1], -math.pi*0.5)
    sim.setJointTargetPosition(rotJointHandles[2], -math.pi*0.5)

    local result, _, _, detectedObjectHandle = sim.readProximitySensor(targetDetectionSensor)

    if result > 0 and detectedObjectHandle then
        local detectedAlias = sim.getObjectAlias(detectedObjectHandle)
        local detectedPosition = sim.getObjectPosition(detectedObjectHandle, -1)

        if detectedAlias == "head" and not detectedHumans[detectedObjectHandle] and isNewDetection(detectedPosition) then
            -- First time detecting this human at a new location
            detectedHumans[detectedObjectHandle] = true
            table.insert(detectedHumanPositions, detectedPosition)
            releaseObject()
            spawnGoalDummy(detectedPosition)

            -- Change sensor color to green when detecting a human
            sim.setObjectColor(targetDetectionSensor, 0, sim.colorcomponent_ambient_diffuse, {0, 1, 0})

            -- Store the time when a human was last detected
            lastDetectionTime = sim.getSimulationTime()
        end
    else
        -- Check if enough time has passed since the last detection
        if lastDetectionTime and (sim.getSimulationTime() - lastDetectionTime) > 1 then
            -- Change sensor color back to blue when no human is detected for 1 second
            sim.setObjectColor(targetDetectionSensor, 0, sim.colorcomponent_ambient_diffuse, {0, 0, 1})
            lastDetectionTime = nil -- Reset detection timer
        end
    end
end
