sim=require'sim'

local hasFoundTarget = false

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
    
    hasPrintedCoordinates = false
    
    -- Set sensor color to blue initially
    sim.setObjectColor(targetDetectionSensor, 0, sim.colorcomponent_ambient_diffuse, {0, 0, 1})
    
    print("Searching for human...")
end

function releaseObject()
    if closing then
        print("Releasing gripper...")
        sim.setJointTargetForce(closingJointHandles[1], 10)
        sim.setJointTargetVelocity(closingJointHandles[1], 0.05)
        sim.setJointTargetForce(closingJointHandles[2], 10)
        sim.setJointTargetVelocity(closingJointHandles[2], 0.05)
        closing = false
    end
end

function spawnGoalDummy(position)
    local dummyHandle = sim.createDummy(0.05) -- Create a small dummy
    sim.setObjectPosition(dummyHandle, -1, position) -- Set its position
    sim.setObjectAlias(dummyHandle, "GoalDummy") -- Name it for reference
    print("Goal dummy spawned at:", string.format("%.3f, %.3f, %.3f", position[1], position[2], position[3]))
end

function sysCall_cleanup()
end

function sysCall_actuation()
    sim.setJointTargetPosition(rotJointHandles[1], -math.pi*0.5)
    sim.setJointTargetPosition(rotJointHandles[2], -math.pi*0.5)
    
    local result, _, _, detectedObjectHandle = sim.readProximitySensor(targetDetectionSensor)
    if result > 0 and detectedObjectHandle then
        local detectedAlias = sim.getObjectAlias(detectedObjectHandle)
        
        if detectedAlias == "head" then
            if closing then
                releaseObject()
                sim.setObjectColor(targetDetectionSensor, 0, sim.colorcomponent_ambient_diffuse, {0, 1, 0})
                
                if not hasPrintedCoordinates then
                    local detectedPosition = sim.getObjectPosition(detectedObjectHandle, -1)
                    print(string.format("Human found at: %.3f, %.3f, %.3f", detectedPosition[1], detectedPosition[2], detectedPosition[3]))
                    spawnGoalDummy(detectedPosition) -- Spawn the goal dummy at the detected position
                    hasPrintedCoordinates = true
                end
            end
        else
            sim.setObjectColor(targetDetectionSensor, 0, sim.colorcomponent_ambient_diffuse, {0, 0, 1})
        end
    else
        sim.setObjectColor(targetDetectionSensor, 0, sim.colorcomponent_ambient_diffuse, {0, 0, 1})
    end
end
