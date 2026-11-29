# Multi-Robot Search and Rescue: First Version

**Author:** Kyaw Linn Khant

![Python](https://img.shields.io/badge/Python-3-3776AB?style=flat-square&logo=python)
![PyQt5](https://img.shields.io/badge/PyQt5-GUI-41CD52?style=flat-square&logo=qt)
![CoppeliaSim](https://img.shields.io/badge/CoppeliaSim-ZMQ_Remote_API-444444?style=flat-square)
![OMPL](https://img.shields.io/badge/OMPL-Path_Planning-444444?style=flat-square)

The first version of a CoppeliaSim search-and-rescue mission with a quadcopter and a ground robot, BoomBot. This version builds the ground side: OMPL path planning for BoomBot, a drone that patrols the area on waypoints, and the PyQt5 apps used to drive the mission.

The finished project, with drone-based victim detection and the full ground-control app, is in [Navigation_MobileRobot_Drone](https://github.com/KyawLinnKhant/Navigation_MobileRobot_Drone).

Portfolio page: [kyawlinnkhant.github.io/KyawLinnKhant/project.html?id=searchrescue](https://kyawlinnkhant.github.io/KyawLinnKhant/project.html?id=searchrescue)

---

## What is here

**BoomBot path planning (`Boombot.lua`, `ompl.lua`)**
- Plans a collision-free 2D path to a goal dummy with OMPL, draws the path in the scene and follows it.
- The planner can be switched at runtime between 21 OMPL algorithms (RRT*, RRTConnect, BIT*, PRM*, FMT, KPIECE1 and others). `ompl.lua` is the earlier standalone planning script.
- Three proximity sensors on the front handle local obstacle avoidance, and a SICK TiM310 laser scanner model is mounted on the robot.

**Quadcopter patrol (`Quadcopter.lua`, `floor.lua`)**
- The floor script generates an inward spiral of waypoints and the quadcopter flies it on command, then retraces it in reverse for a second pass. Patrol can be started, paused and resumed.

**PyQt5 apps**

| File | Role |
|------|------|
| `kk23acu_mrnd_application.py` | First mission app: start and stop the simulation, drone patrol, live camera, snapshots and aerial shot, set and pause navigation goals, choose the planner |
| `kk23acu_mrnd_navigation.py` | Later navigation app: live and depth camera feeds, aerial map with click-to-set goals, up to five stored points, speed control, and manual driving with W, A, S and D |
| `kk23acu_mrnd_application.ui` | Qt Designer layout |

Both apps talk to the running scene through the CoppeliaSim ZMQ Remote API.

**Scene scripts:** `Kinect.lua` (RGB-D camera), `SickTIM310.lua` (laser scanner), `base.lua`, `Person_to_Detect.lua` and `siren.lua` (scene props).

## Running

1. Install the Python dependencies:
   ```bash
   pip install PyQt5 opencv-python numpy icecream coppeliasim-zmqremoteapi-client
   ```
2. Open the CoppeliaSim scene and attach each Lua script to the object of the same name. The scene file is not included in this repo.
3. Start one of the apps, for example `python kk23acu_mrnd_navigation.py`.

The apps import generated UI modules (`kk23acu`, `qt5_mrnd`) and load `qt5_mrnd_new1_main.ui`. Regenerate them from the `.ui` file with `pyuic5` if they are missing.
