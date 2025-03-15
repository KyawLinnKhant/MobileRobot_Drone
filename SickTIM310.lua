sim = require 'sim'

function sysCall_init() 
    -- Initialize handles for sensors, joints, and reference point
    visionSensor1Handle = sim.getObjectHandle("./sensor1")
    visionSensor2Handle = sim.getObjectHandle("./sensor2")
    joint1Handle = sim.getObjectHandle("./joint1")
    joint2Handle = sim.getObjectHandle("./joint2")
    sensorRefHandle = sim.getObjectHandle("./ref")

    maxScanDistance = 4
    sim.setObjectFloatParam(visionSensor1Handle, sim.visionfloatparam_far_clipping, maxScanDistance)
    sim.setObjectFloatParam(visionSensor2Handle, sim.visionfloatparam_far_clipping, maxScanDistance)
    maxScanDistance_ = maxScanDistance * 0.9999

    scanningAngle = 270 * math.pi / 180
    sim.setObjectFloatParam(visionSensor1Handle, sim.visionfloatparam_perspective_angle, scanningAngle / 2)
    sim.setObjectFloatParam(visionSensor2Handle, sim.visionfloatparam_perspective_angle, scanningAngle / 2)

    sim.setJointPosition(joint1Handle, -scanningAngle / 4)
    sim.setJointPosition(joint2Handle, scanningAngle / 4)

    red = {1, 0, 0}
    lines = sim.addDrawingObject(sim.drawing_lines, 1, 0, -1, 1000, red)
    showLines = true

    -- Initialize sensor state flag
    notFirstHere = false

    -- Initialize robot motor handles
    motorHandles = {-1, -1}
    Robot = sim.getObjectHandle('/bubbleRob')
    motorHandles[1] = sim.getObjectHandle('/bubbleRob/leftMotor')
    motorHandles[2] = sim.getObjectHandle('/bubbleRob/rightMotor')

    -- Set initial speed
    minMaxSpeed = {45 * math.pi / 180, 360 * math.pi / 180}
    speed = (minMaxSpeed[1] + minMaxSpeed[2]) * 0.5  -- Initial speed value
end

function sysCall_cleanup() 
    -- Cleanup drawing objects when simulation is stopped
    sim.removeDrawingObject(lines)
end 

function sysCall_sensing() 
    -- Initialize the measured data table
    measuredData = {}

    if notFirstHere then
        -- Skip the very first reading
        sim.addDrawingObjectItem(lines, nil)
        
        -- Read data from both vision sensors
        local r, t1, u1 = sim.readVisionSensor(visionSensor1Handle)
        local r, t2, u2 = sim.readVisionSensor(visionSensor2Handle)

        -- Matrix transformations for the sensors
        local m1 = sim.getObjectMatrix(visionSensor1Handle)
        local m01 = sim.getObjectMatrix(sensorRefHandle)
        m01 = sim.getMatrixInverse(m01)
        m01 = sim.multiplyMatrices(m01, m1)

        local m2 = sim.getObjectMatrix(visionSensor2Handle)
        local m02 = sim.getObjectMatrix(sensorRefHandle)
        m02 = sim.getMatrixInverse(m02)
        m02 = sim.multiplyMatrices(m02, m2)

        -- Process data from the first sensor (visionSensor1)
        if u1 then
            local p = {0, 0, 0}
            p = sim.multiplyVector(m1, p)
            local t = {p[1], p[2], p[3], 0, 0, 0}
            for j = 0, u1[2] - 1, 1 do
                for i = 0, u1[1] - 1, 1 do
                    local w = 2 + 4 * (j * u1[1] + i)
                    local v1, v2, v3, v4 = u1[w+1], u1[w+2], u1[w+3], u1[w+4]
                    if v4 < maxScanDistance_ then
                        p = {v1, v2, v3}
                        p = sim.multiplyVector(m01, p)
                        table.insert(measuredData, p[1])
                        table.insert(measuredData, p[2])
                        table.insert(measuredData, p[3])
                    end
                    if showLines then
                        p = {v1, v2, v3}
                        p = sim.multiplyVector(m1, p)
                        t[4], t[5], t[6] = p[1], p[2], p[3]
                        sim.addDrawingObjectItem(lines, t)
                    end
                end
            end
        end

        -- Process data from the second sensor (visionSensor2)
        if u2 then
            local p = {0, 0, 0}
            p = sim.multiplyVector(m2, p)
            local t = {p[1], p[2], p[3], 0, 0, 0}
            for j = 0, u2[2] - 1, 1 do
                for i = 0, u2[1] - 1, 1 do
                    local w = 2 + 4 * (j * u2[1] + i)
                    local v1, v2, v3, v4 = u2[w+1], u2[w+2], u2[w+3], u2[w+4]
                    if v4 < maxScanDistance_ then
                        p = {v1, v2, v3}
                        p = sim.multiplyVector(m02, p)
                        table.insert(measuredData, p[1])
                        table.insert(measuredData, p[2])
                        table.insert(measuredData, p[3])
                    end
                    if showLines then
                        p = {v1, v2, v3}
                        p = sim.multiplyVector(m2, p)
                        t[4], t[5], t[6] = p[1], p[2], p[3]
                        sim.addDrawingObjectItem(lines, t)
                    end
                end
            end
        end
    end

    notFirstHere = true
    if measuredData and #measuredData > 0 then
        -- Pack the data for use elsewhere in the simulation
        local data = sim.packFloatTable(measuredData)
        sim.setStringSignal("measuredDataAtThisTime", data)
    else
        -- Clear signal if no data
        sim.clearStringSignal("measuredDataAtThisTime")
    end
end

function coroutineMain()
    local previousTurn = 0

    -- Main loop
    while true do
        -- Get the measured data from the vision sensors
        local data = sim.getStringSignal("measuredDataAtThisTime")
        if data then
            local measuredData = sim.unpackFloatTable(data)

            -- Assuming the data contains obstacle information (example: front, left, right distances)
            local freeLeft = measuredData[1] or 0
            local freeFront = measuredData[2] or 0
            local freeRight = measuredData[3] or 0

            -- Use dynamic obstacle avoidance logic based on the measured data
            if freeFront > 1 then
                -- Move forward if there is space ahead
                sim.setJointTargetVelocity(motorHandles[1], speed)
                sim.setJointTargetVelocity(motorHandles[2], speed)
            elseif freeLeft > freeRight then
                -- Turn left if the left side is free
                sim.setJointTargetVelocity(motorHandles[1], speed / 2)
                sim.setJointTargetVelocity(motorHandles[2], -speed / 2)
                previousTurn = 1
            else
                -- Turn right if the right side is free
                sim.setJointTargetVelocity(motorHandles[1], -speed / 2)
                sim.setJointTargetVelocity(motorHandles[2], speed / 2)
                previousTurn = -1
            end
        else
            -- If no valid data, stop the robot
            sim.setJointTargetVelocity(motorHandles[1], 0)
            sim.setJointTargetVelocity(motorHandles[2], 0)
        end

        -- Allow other threads to run
        sim.switchThread()
    end
end
