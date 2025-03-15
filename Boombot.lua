sim = require 'sim'
simUI = require 'simUI'

function sysCall_init()
    corout = coroutine.create(coroutineMain) -- Create coroutine for the main logic
end

function sysCall_actuation()
    -- Resume the coroutine if it's not finished
    if coroutine.status(corout) ~= 'dead' then
        local ok, errorMsg = coroutine.resume(corout)
        if not ok then
            error(debug.traceback(corout, errorMsg), 2) -- Handle errors gracefully
        end
    end
end

function coroutineMain()
    -- Initialize variables and get object handles
    motorHandles = {-1, -1}
    Robot = sim.getObjectHandle('/bubbleRob')  -- Ensure this matches the scene
    motorHandles[1] = sim.getObjectHandle('/bubbleRob/leftMotor')
    motorHandles[2] = sim.getObjectHandle('/bubbleRob/rightMotor')

    sensorMiddle = sim.getObjectHandle('/bubbleRob/sensingNose')
    sensorLeft = sim.getObjectHandle('/bubbleRob/sensingNose1')
    sensorRight = sim.getObjectHandle('/bubbleRob/sensingNose2')

    minMaxSpeed = {45 * math.pi / 180, 360 * math.pi / 180}
    forwardTime = 0  -- Timer for forward movement when obstacles are detected on both sides
    moveForwardDuration = 3  -- Move forward for 3 seconds
    backUntilTime = -1 -- Variable to track backward movement time

    -- UI for controlling speed
    xml = '<ui title="Speed Control" closeable="false" resizeable="false" activate="false">'..[[
                <hslider minimum="0" maximum="100" on-change="speedChange_callback" id="1"/>
            <label text="Speed" style="* {margin-left: 300px;}"/>
        </ui>
        ]]
    ui = simUI.create(xml)
    speed = (minMaxSpeed[1] + minMaxSpeed[2]) * 0.5
    simUI.setSliderValue(ui, 1, 100 * (speed - minMaxSpeed[1]) / (minMaxSpeed[2] - minMaxSpeed[1]))

    -- Track the previous turn direction (1 for left, -1 for right, 0 for no turn)
    local turnDirection = 1  -- Start by turning left

    while true do
        -- Read proximity sensor results
        local resultMiddle = sim.readProximitySensor(sensorMiddle)
        local resultRight = sim.readProximitySensor(sensorRight)
        local resultLeft = sim.readProximitySensor(sensorLeft)

        -- Check if obstacles are detected on both left and right
        if resultLeft > 0 and resultRight > 0 then
            -- Move forward when obstacles are detected on both left and right
            if forwardTime == 0 then
                forwardTime = sim.getSimulationTime() + moveForwardDuration
            end
            -- Move forward
            sim.setJointTargetVelocity(motorHandles[1], speed)
            sim.setJointTargetVelocity(motorHandles[2], speed)
        else
            forwardTime = 0  -- Reset forward time if no obstacles on both sides
        end

        -- After 3 seconds of moving forward, check the middle sensor
        if forwardTime > 0 and sim.getSimulationTime() > forwardTime then
            -- If obstacle is detected in front (middle sensor)
            if resultMiddle > 0 then
                -- Move backward and turn for 2 seconds if middle sensor detects an obstacle
                sim.setJointTargetVelocity(motorHandles[1], -speed / 2)  -- Move backward (left motor slower)
                sim.setJointTargetVelocity(motorHandles[2], -speed / 1.5)  -- Turn while moving backward (right motor slower)

                -- Wait for 2 seconds while moving backward and turning
                sim.wait(2)

                -- After moving backward and turning, alternate the turn direction
                if turnDirection == 1 then
                    -- If it's time to turn left
                    sim.setJointTargetVelocity(motorHandles[1], -speed / 1)
                    sim.setJointTargetVelocity(motorHandles[2], speed / 4)
                    turnDirection = -1  -- Next turn will be to the right
                else
                    -- If it's time to turn right
                    sim.setJointTargetVelocity(motorHandles[1], speed / 4)
                    sim.setJointTargetVelocity(motorHandles[2], -speed / 1)
                    turnDirection = 1  -- Next turn will be to the left
                end

                -- Reset backward time to prevent multiple backward movements
                backUntilTime = -1
            end
        end

        -- If no forward movement, proceed with normal obstacle avoidance
        if resultLeft == 0 and resultMiddle == 0 and resultRight == 0 then
            -- No obstacle, move forward
            sim.setJointTargetVelocity(motorHandles[1], speed)
            sim.setJointTargetVelocity(motorHandles[2], speed)
        elseif resultMiddle > 0 then
            -- Obstacle in the middle, move backward and turn at the same time for 3 seconds
            sim.setJointTargetVelocity(motorHandles[1], -speed / 1)  -- Move backward
            sim.setJointTargetVelocity(motorHandles[2], -speed / 2)  -- Turn while moving backward (adjust right wheel speed)

            -- Wait for 3 seconds while moving backward and turning
            sim.wait(2)

            -- After moving backward and turning, alternate the turn direction
            if turnDirection == 1 then
                -- If it's time to turn left
                sim.setJointTargetVelocity(motorHandles[1], -speed / 1)
                sim.setJointTargetVelocity(motorHandles[2], speed / 4)
                turnDirection = -1  -- Next turn will be to the right
            else
                -- If it's time to turn right
                sim.setJointTargetVelocity(motorHandles[1], speed / 4)
                sim.setJointTargetVelocity(motorHandles[2], -speed / 1)
                turnDirection = 1  -- Next turn will be to the left
            end
        elseif resultLeft > 0 and resultMiddle > 0 then
            -- Obstacle in front and left, turn right
            sim.setJointTargetVelocity(motorHandles[1], speed / 2)
            sim.setJointTargetVelocity(motorHandles[2], -speed / 1)
        elseif resultRight > 0 and resultMiddle > 0 then
            -- Obstacle in front and right, turn left
            sim.setJointTargetVelocity(motorHandles[1], -speed / 1)
            sim.setJointTargetVelocity(motorHandles[2], speed / 2)
        elseif resultLeft > 0 then
            -- Obstacle on the left, turn right
            sim.setJointTargetVelocity(motorHandles[1], speed / 2)
            sim.setJointTargetVelocity(motorHandles[2], -speed / 1)
        elseif resultRight > 0 then
            -- Obstacle on the right, turn left
            sim.setJointTargetVelocity(motorHandles[1], -speed / 1)
            sim.setJointTargetVelocity(motorHandles[2], speed / 2)
        end

        -- Allow other threads to run in the simulator
        sim.switchThread()
    end
end

function speedChange_callback(ui, id, newVal)
    speed = minMaxSpeed[1] + (minMaxSpeed[2] - minMaxSpeed[1]) * newVal / 100
end
