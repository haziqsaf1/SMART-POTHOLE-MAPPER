# Smart Pothole Mapper

An IoT-based road damage detection and spatial monitoring system built for **German-Malaysian Institute (GMI)** to automate campus road inspections, verify hazards visually, and streamline facility maintenance workflows.

---

## Table of Contents
- [Problem Statement](#problem-statement)
- [Project Objectives](#project-objectives)
- [Key Features](#key-features)
- [System Architecture & Tech Stack](#system-architecture--tech-stack)
- [Application Interface](#application-interface)
- [Team Members](#team-members)

---

## Problem Statement
1. **Slow Manual Inspections:** Traditional campus road inspections rely on delayed user reporting, creating immediate safety hazards for drivers.
2. **High False Positives:** Single-sensor detection systems frequently trigger false positives and fail to accurately classify pothole severity.
3. **Lack of Spatial Visibility:** GMI Facilities Management lacks a real-time spatial dashboard to receive immediate hazard alerts and track defect locations.

---

## Project Objectives
- **Automated IoT Detection:** Develop an IoT-based system that automatically detects campus road damage using vehicle-mounted sensors.
- **Real-Time Spatial Dashboard:** Build a mobile dashboard that displays detected road hazards on an interactive map and dispatches real-time notifications.
- **Multi-Sensor Verification:** Integrate camera imagery and accelerometer data to assess pothole severity and eliminate false detections.

---

## Key Features
- **Dual-Mechanism Hazard Detection:** Combines a 100Hz **MPU6050 accelerometer** for road vibration/impact sensing with an **OV5640 camera** processed by an **ESP32** for visual verification before logging a hazard.
- **Lightweight MQTT Communication:** Transmits JSON-formatted damage reports via MQTT (over **SIMCom A7670E**) with a built-in state machine to handle network interruptions gracefully.
- **Real-Time Map Visualization:** Built with **Flutter**, **FlutterMap**, and **Firebase Realtime Database** to plot live color-coded hazard markers across campus.
- **Severity Classification:** Evaluates vibration intensity ($g$-force) to classify road damage into three levels:
  - **Low / Minor**
  - **Medium / Moderate**
  - **High / Critical**
- **Road Damage Management & Reporting:** Role-based interface for GMI Facilities Management to assign repair tickets, monitor maintenance statuses (`Unassigned`, `In Progress`, `To Review`, `Fixed`), receive push notifications for critical hazards, and generate automated **ISO A4 PDF Facilities Maintenance & Asset Management Reports**.

---

## System Architecture & Tech Stack

| Layer | Technologies / Components |
| :--- | :--- |
| **Microcontroller & Sensors** | ESP32, MPU6050 Accelerometer (100Hz), OV5640 Camera |
| **Connectivity & Protocol** | SIMCom A7670E, MQTT Protocol (JSON payload), Smartphone Built-in GPS |
| **Backend & Database** | Firebase Realtime Database |
| **Mobile Application** | Flutter, FlutterMap |
| **Design Tools** | Figma Mirror|

---

## Application Interface
1. **Authentication:** Secure login portal for registered users and facility officers.
2. **Live Hazard Map:** Real-time campus map displaying device location and color-coded hazard pins (`Critical`, `Moderate`, `Minor`).
3. **Repair Ticket Management:** Centralized ticket tracker categorized by status, displaying road location, priority score, and assigned technician.
4. **Hazard Details View:** Displays live capture imagery, exact GPS coordinates, estimated dimensions (width & depth), reporting node ID (e.g., `esp32-001`), and timestamps.
5. **Automated PDF Report Generator:** One-click export of formal maintenance audit reports complete with incident metrics and photographic evidence.
6. **Admin Profile & Device Monitor:** Tracks ticket statistics, saved reports, light/dark theme toggles, and live ESP32 microcontroller uptime/ping status.

---
