sim = require "sim"
function sysCall_init()
    -- ? Get wheel handles
    leftWheel = sim.getObject("/motor1")  -- Modify if needed
    rightWheel = sim.getObject("/motor2")  -- Modify if needed

    -- ? Verify if the wheels exist
    if leftWheel == -1 or rightWheel == -1 then
        print("[ERROR] Wheels not found! Check object names in Scene Hierarchy.")
        return
    end

    -- ? Get sensor handles
    lidarSignal = "measuredDataAtThisTime"  -- LiDAR signal from the provided script
    depthCam = sim.getObject("/depth")  -- Kinect Depth Sensor (optional)
    rgbCam = sim.getObject("/rgb")  -- Kinect RGB Camera (optional)

    -- ? Set movement parameters
    force = 3.0  -- Adjust force for correct movement
    turnForce = 2.0  -- Adjust for turning
    obstacleDistance = 0.5  -- Threshold for obstacle detection
end

function detectObstacle()
    local measuredData = sim.getStringSignal(lidarSignal)  -- Read LiDAR data

    if measuredData then
        local unpackedData = sim.unpackFloatTable(measuredData)  -- Convert signal to float table

        if #unpackedData > 0 then
            local minDistance = math.huge

            for i = 1, #unpackedData, 3 do
                local x = unpackedData[i]
                local y = unpackedData[i + 1]
                local z = unpackedData[i + 2]
                local distance = math.sqrt(x * x + y * y + z * z)

                if distance < minDistance then
                    minDistance = distance
                end
            end

            print("LiDAR: Closest Obstacle at: ", minDistance)

            if minDistance < obstacleDistance then
                return true  -- Obstacle detected
            end
        end
    end

    return false  -- No obstacle detected
end

function moveForward()
    sim.addForce(leftWheel, {force, 0, 0}, {0, 0, 0})
    sim.addForce(rightWheel, {force, 0, 0}, {0, 0, 0})
end

function stop()
    sim.addForce(leftWheel, {0, 0, 0}, {0, 0, 0})
    sim.addForce(rightWheel, {0, 0, 0}, {0, 0, 0})
end

function turnLeft()
    print("Turning Left!")
    sim.addForce(leftWheel, {-turnForce, 0, 0}, {0, 0, 0})
    sim.addForce(rightWheel, {turnForce, 0, 0}, {0, 0, 0})
    sim.wait(1)  -- Turn for 1 second
end

function turnRight()
    print("Turning Right!")
    sim.addForce(leftWheel, {turnForce, 0, 0}, {0, 0, 0})
    sim.addForce(rightWheel, {-turnForce, 0, 0}, {0, 0, 0})
    sim.wait(1)  -- Turn for 1 second
end

function sysCall_actuation()
    if detectObstacle() then
        stop()
        sim.wait(0.5)
        
        -- Randomly decide whether to turn left or right
        if math.random() > 0.5 then
            turnLeft()
        else
            turnRight()
        end
    else
        moveForward()
    end
end
