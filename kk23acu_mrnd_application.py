# To replace qt5_mrnd_main by loading with loadui function
# Version 1.0 completed on 20 December 2024
from PyQt5 import QtWidgets, QtGui, QtCore
from coppeliasim_zmqremoteapi_client import RemoteAPIClient
from qt5_mrnd import Ui_MainWindow
from PyQt5.uic import loadUi
from PyQt5.QtCore import QTimer, Qt
import numpy as np
import cv2
# from PyQt5.QtGui import QImage, QPixmap
from icecream import ic
import sys
import os

class ClickableGView(QtWidgets.QGraphicsView):
    def __init__(self, parent=None):
        super().__init__(parent)

    def mousePressEvent(self, event):
        scene_pos = self.mapToScene(event.pos())
        parent = self.parent()
        if hasattr(parent, 'registerClick'):
            parent.registerClick(scene_pos.x(), scene_pos.y())
        super().mousePressEvent(event)

class MainApp(QtWidgets.QMainWindow):
    def __init__(self):
        super(MainApp, self).__init__()
        loadUi("qt5_mrnd_new1_main.ui", self) #kk23acu_mrnd_application.ui #qt5_mrnd_new1_main.ui
        self.actionCall_CS_sript.triggered.connect(self.on_call_cs_script)
        self.actionStart_Simulation.triggered.connect(self.on_start_simulation)
        self.actionStop_Simulation.triggered.connect(self.on_stop_simulation)
        self.actionSnapShot.triggered.connect(self.on_snapshot)
        self.actionArialShot.triggered.connect(self.on_arialshot)
        self.actionLive_Camera.triggered.connect(self.on_live_cam)
        self.actionRotate_camera.triggered.connect(self.on_rotate_cam)
        self.actionWaypoint_init.triggered.connect(self.on_Waypt_init)
        self.actionPetrol_drone.triggered.connect(self.on_petrol_drone)
        self.actionDrone_pause.triggered.connect(self.on_pause_drone)
        self.actionmove_Dummy.triggered.connect(self.on_move_goal)
        self.actionmove_Robot.triggered.connect(self.on_move_robot)
        self.actionpause_Robot.triggered.connect(self.on_pause_robot)
        # Init all the event-driven click to be disabled
        self.falsify_click()
        self.mapView = self.findChild(QtWidgets.QGraphicsView, "mapView")
        self.mapView.__class__ = ClickableGView
        self.mapView.parent().registerClick = self.registerClick
        self.timer = QTimer()
        self.timer.timeout.connect(self.perform_task)
        self.robArrtimer = QTimer()
        self.robArrtimer.timeout.connect(self.query_arr)
        self.actionset_Algo_num.triggered.connect(self.nav_setnum)
        self.clearTerminal.clicked.connect(self.clearTerminalMethod)
        self.my_terminal.append("PLEASE Click 'Call_CS_script'")

    def clearTerminalMethod(self):
        self.my_terminal.clear()

    def falsify_click(self):
        self.actionStart_Simulation.setEnabled(False)
        self.actionStop_Simulation.setEnabled(False)
        self.actionArialShot.setEnabled(False)
        self.actionLive_Camera.setEnabled(False)
        self.actionSnapShot.setEnabled(False)
        self.actionRotate_camera.setEnabled(False)
        self.actionWaypoint_init.setEnabled(False)
        self.actionPetrol_drone.setEnabled(False)
        self.actionDrone_pause.setEnabled(False)
        self.actionmove_Dummy.setEnabled(False)
        self.actionmove_Robot.setEnabled(False)
        self.actionpause_Robot.setEnabled(False)
        self.actionset_Algo_num.setEnabled(False)

    def drone_command(self, command, data=None):
        input_data = {"command": command, "data":data}
        result2 = self.sim.callScriptFunction("handleCommand", self.floorHandle, input_data)
        ic(result2)
        return(result2)

    def on_call_cs_script(self):
        self.client = RemoteAPIClient()
        self.sim = self.client.require('sim')

        # Load the scene
        self.sim.loadScene(
            self.sim.getStringParam(self.sim.stringparam_scenedefaultdir) + '/mrnd/kk23acu_mrnd_application.ttt')

        # Get object handles
        self.visionSensorHandle = self.sim.getObject('/Vision_csRobot')
        self.floorHandle = self.sim.getScript(self.sim.scripttype_childscript, "/Floor")
        self.sirenHandle = self.sim.getScript(self.sim.scripttype_childscript,
                                              "/mobileRobot/body/Siren")  # Tutorial 3-4
        self.myDummyHandle = self.sim.getObject('./goalDummy')
        self.childRobotHandle = self.sim.getScript(self.sim.scripttype_childscript, "/mobileRobot")

        ic(self.childRobotHandle)  # Debugging: Check if this is valid

        if self.childRobotHandle == -1:
            self.my_terminal.append("Error: childRobotHandle not found! Check script path.")
            return  # Exit if the handle is not found

        self.mapSensorHandle = self.sim.getObject('/Vision_sensor')

        # Set UI elements
        self.cam_angle_val.setText("90")
        self.nav_val.setText("16")
        self.x_val.setText("0.0")
        self.y_val.setText("0.0")
        self.z_val.setText("0.0")

        status = "Script Loaded"
        ic(status)
        self.my_terminal.append(status)

        # Enable simulation controls
        self.actionStart_Simulation.setEnabled(True)
        self.actionStop_Simulation.setEnabled(False)  # Only enable this after simulation starts
        self.actionSnapShot.setEnabled(True)
        self.actionArialShot.setEnabled(True)
        self.actionLive_Camera.setEnabled(True)
        self.actionRotate_camera.setEnabled(True)
        self.actionWaypoint_init.setEnabled(True)
        self.actionPetrol_drone.setEnabled(True)
        self.actionDrone_pause.setEnabled(True)
        self.actionmove_Dummy.setEnabled(True)
        self.actionmove_Robot.setEnabled(True)
        self.actionpause_Robot.setEnabled(True)

    def on_Waypt_init(self):
        self.waypoints = [
            [2.5, -2.5, 2],
            [-2.5, -2.5, 2],
            [-2.5, 2.5, 2],
            [2.5, 2.5, 2],
            [2.5, -2.5, 2]
        ]
        status = self.drone_command("SET_WAYPOINTS", self.waypoints)
        ic(status)
        self.my_terminal.append(status)

    def on_petrol_drone(self):
        status = self.drone_command("START_WAYPOINTS")
        ic(status)
        self.my_terminal.append(status)

    def on_pause_drone(self):
        status = self.drone_command("STOP_WAYPOINTS")
        ic(status)
        self.my_terminal.append(status)

    def on_start_simulation(self):
        self.sim.startSimulation()
        self.actionStart_Simulation.setEnabled(False)
        self.actionStop_Simulation.setEnabled(True)
        self.actionArialShot.setEnabled(True)
        self.actionLive_Camera.setEnabled(True)
        self.actionSnapShot.setEnabled(True)
        self.actionRotate_camera.setEnabled(True)
        self.actionWaypoint_init.setEnabled(True)
        self.actionmove_Dummy.setEnabled(True)
        self.actionset_Algo_num.setEnabled(True)
        status = "Simulation Started"
        ic(status)
        self.my_terminal.append(status)

    def on_stop_simulation(self):
        self.sim.stopSimulation()
        status = "Simulation Stopped"
        ic(status)
        self.my_terminal.append(status)

        self.actionStart_Simulation.setEnabled(True)
        self.actionStop_Simulation.setEnabled(False)  # Disable stop button

        # Stop query timer to prevent script function calls after simulation stops
        if self.robArrtimer.isActive():
            self.robArrtimer.stop()

    def on_snapshot(self):
        img, [resX, resY] = self.sim.getVisionSensorImg(self.visionSensorHandle)
        img = np.frombuffer(img, dtype=np.uint8).reshape(resY, resX, 3)
        img = cv2.flip(cv2.cvtColor(img, cv2.COLOR_BGR2RGB), 0)
        height, width, channel = img.shape
        bytes_per_line = 3 * width
        q_img = QtGui.QImage(img.data, width, height, bytes_per_line, QtGui.QImage.Format_RGB888)
        pixmap = QtGui.QPixmap.fromImage(q_img)
        scene = QtWidgets.QGraphicsScene()
        scene.addPixmap(pixmap)
        self.graphicsView.setScene(scene)
        status = "Snap_shot Robot Camera"
        ic(status)
        self.my_terminal.append(status)

    def on_rotate_cam(self):
        camera_rotate_angle_text = self.cam_angle_val.text()
        camera_rotate_angle = float(camera_rotate_angle_text)
        camera_rotate_angle_formatted = format(camera_rotate_angle, ".1f")
        current_pose = self.sim.getObjectPose(self.visionSensorHandle, -1)
        # current_pose = position and an orientation (quaternion) has 7 float values
        rotation_axis = [0, 0, 1];  # y-axis
        axis_pos = current_pose[:3]  # Extracting the first three elements (position part)
        camera_rotate_angle
        new_pose = self.sim.rotateAroundAxis(current_pose, rotation_axis, axis_pos, (camera_rotate_angle/360)* 6.28)
        self.sim.setObjectPose(self.visionSensorHandle, -1, new_pose)
        status = "Camera +90 rotated"
        ic(status)
        self.my_terminal.append(status)

    def on_live_cam(self):
        if self.timer.isActive():
            self.timer.stop()
            status = "Robot Camera Off"
        else:
            self.timer.start(300)
            status = "Robot Camera goes Live"

        ic(status)
        self.my_terminal.append(status)

    def on_arialshot(self):
        img, [self.resX, self.resY] = self.sim.getVisionSensorImg(self.mapSensorHandle)
        img = np.frombuffer(img, dtype=np.uint8).reshape(self.resY, self.resX, 3)
        img = cv2.flip(cv2.cvtColor(img, cv2.COLOR_BGR2RGB), 0)
        self.img_rgb = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
        height, width, channel = img.shape
        bytes_per_line = 3 * width
        q_img = QtGui.QImage(self.img_rgb.data, width, height, bytes_per_line, QtGui.QImage.Format_RGB888)
        pixmap = QtGui.QPixmap.fromImage(q_img)
        scene = QtWidgets.QGraphicsScene()
        scene.addPixmap(pixmap)
        self.mapView.setScene(scene)
        status = "Map View"
        ic(status)
        self.my_terminal.append(status)

    def perform_task(self):
        img, [resX, resY] = self.sim.getVisionSensorImg(self.visionSensorHandle)

        if img is None:
            ic("Error: No image received from Vision Sensor")
            return

        img = np.frombuffer(img, dtype=np.uint8).reshape(resY, resX, 3)
        img = cv2.flip(cv2.cvtColor(img, cv2.COLOR_BGR2RGB), 0)

        height, width, channel = img.shape
        bytes_per_line = 3 * width
        q_img = QtGui.QImage(img.data, width, height, bytes_per_line, QtGui.QImage.Format_RGB888)
        pixmap = QtGui.QPixmap.fromImage(q_img)

        scene = QtWidgets.QGraphicsScene()
        scene.addPixmap(pixmap)

        self.graphicsView.setScene(scene)

    def on_move_goal(self):
        endRefX_txt = self.x_val.text()
        endRefX = float(endRefX_txt)
        endRefX = format(endRefX, ".1f")
        endRefY_txt = self.y_val.text()
        endRefY = float(endRefY_txt)
        endRefY = format(endRefY, ".1f")
        new_position = [endRefX , endRefY, 0]
        self.sim.setObjectPosition(self.myDummyHandle, -1, new_position)
        status = "Goal Dummy is moved"
        ic(status)
        self.my_terminal.append(status)

    def on_move_robot(self):
        result = self.sim.callScriptFunction("pauseRunSetnavQuery", self.childRobotHandle, "PAUSE")
        self.actionmove_Robot.setEnabled(False)  # Disable move button
        self.actionpause_Robot.setEnabled(True)  # Enable pause button

        if not self.robArrtimer.isActive():
            self.robArrtimer.start(1000)  # Start querying robot state

        ic(result)
        self.status.setText(result)

    def query_arr(self):
        # Check if simulation is running before making the function call
        if self.sim.getSimulationState() == self.sim.simulation_stopped:
            self.my_terminal.append("Simulation is not running. Cannot query robot status.")
            return

        try:
            rob_status = self.sim.callScriptFunction("pauseRunSetnavQuery", self.childRobotHandle, "QUERY")
            ic(rob_status)  # Debugging line to check status

            if rob_status == "NAV":
                self.actionmove_Robot.setEnabled(True)  # Allow moving again
                self.actionpause_Robot.setEnabled(False)  # Disable pause
                self.robArrtimer.stop()
                status = "Destination Reached"
            else:
                status = f"Robot Status: {rob_status}"  # Display current status

            self.my_terminal.append(status)
        except Exception as e:
            self.my_terminal.append(f"Error in query_arr(): {e}")
            ic(e)

    def on_pause_robot(self):
        current_status = self.sim.callScriptFunction("pauseRunSetnavQuery", self.childRobotHandle, "QUERY")
        ic(current_status)

        if current_status == "PAUSED":
            result = self.sim.callScriptFunction("pauseRunSetnavQuery", self.childRobotHandle, "RESUME")
            self.actionmove_Robot.setEnabled(False)  # Disable move while running
            self.actionpause_Robot.setEnabled(True)  # Allow pausing
        else:
            result = self.sim.callScriptFunction("pauseRunSetnavQuery", self.childRobotHandle, "PAUSE")
            self.actionmove_Robot.setEnabled(True)  # Enable move when paused
            self.actionpause_Robot.setEnabled(False)  # Disable pause

        ic(result)
        self.status.setText(result)

    def registerClick(self, x, y):
        display_Width = self.mapView.width()
        display_Height = self.mapView.height()
        displayWidth = 250
        displayHeight = 250
        centerX = displayWidth // 2
        centerY = displayHeight // 2
        temp_X = ((x - centerX) / displayWidth) * 10.0
        temp_Y = ((centerY - y) / displayHeight) * 10.0
        coordX = temp_X - 0.16
        coordY = temp_Y + 0.16
        self.x_val.setText(f"{coordX:.2f}")
        self.y_val.setText(f"{coordY:.2f}")
        ic(displayWidth,displayHeight,self.x_val.text(),self.y_val.text())
        imgX = int(((temp_X/10)*display_Width + centerX)/display_Width * self.resX)
        imgY = int((-(temp_Y/10)*display_Height + centerY)/display_Height * self.resY)
        img = np.copy(self.img_rgb) # GET THE MAP COPY
        img = cv2.circle(img, (imgX, imgY), 3, (255, 0, 0), -1) # RED DOT
        height, width, channel = img.shape
        bytes_per_line = 3 * width
        q_img = QtGui.QImage(img.data, width, height, bytes_per_line, QtGui.QImage.Format_RGB888)
        pixmap = QtGui.QPixmap.fromImage(q_img)
        scene = QtWidgets.QGraphicsScene()
        scene.addPixmap(pixmap)
        self.mapView.setScene(scene)
        status = "Goal Shifted"
        ic(status)
        self.my_terminal.append(status)

    def nav_setnum(self):
        strnum = self.nav_val.text()
        result = self.sim.callScriptFunction("updateSearchAlgorithm", self.childRobotHandle, strnum)
        self.nav_selected.setText(result)
        ic(result)

if __name__ == "__main__":
    import sys
    app = QtWidgets.QApplication(sys.argv)
    main_app = MainApp()
    main_app.show()
    sys.exit(app.exec_())
