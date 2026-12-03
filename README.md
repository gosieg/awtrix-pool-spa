# Awtrix NG Native App: Pool & Spa Monitor

A native on-device Berry script for [AWTRIX NG](https://github.com/Blueforcer/awtrix-ng) (Ulanzi TC001 / TC002 pixel clocks) that displays live Pool and Spa temperatures, target setpoints, and pump/heating statuses with Home Assistant integration via MQTT.

> **[Launch Live Interactive Preview in Browser →](https://gosieg.github.io/awtrix-pool-spa/)** (switch between Spa Heating, Ready, Pool Heating & Chiller, and toggle 52×16 / 32×8)

## Previews

| Spa Heating | Target Reached (Ready) | Pool Chiller On |
| :---: | :---: | :---: |
| ![Spa Heating](docs/previews/spa_heating.gif) | ![Spa Ready](docs/previews/spa_ready.gif) | ![Pool Chiller](docs/previews/pool_chiller.gif) |

## Features

- **Native Berry Script:** Runs locally on the clock hardware with zero network lag and smooth rendering (~40 FPS).
- **Static Multi-Line Layout (No Scrolling):**
  - **Tall Displays (TC002, 52×16):** Renders Header on Line 1 (`Pool:` / `Spa:`) and Temperatures on Line 2 (`[cur]° -> [target]°`).
  - **Standard Displays (TC001, 32×8):** Uses an embedded 3×5 micro-font to render header on the top row and `[cur]°->[target]°` cleanly on the bottom row, completely eliminating text scrolling.
- **Auto-Hide When Idle (`should_show()`):** Automatically stays hidden from the clock rotation whenever both heaters and the chiller are off.
- **State-Aware Animations & Pixel Art (v4.1):**
  - **Heating (Pool / Spa):** Flickering animated flame, rising steam wisps, animated flowing heat arrow (`cur° → target°`), and a warm ember shimmer bar along the bottom edge.
  - **Target Reached (Ready):** Current temperature turns **Orange**, paired with twinkling golden sparkles and warm rising steam.
  - **Pool Chiller On:** Cool cyan status with a twinkling/rotating pixel snowflake, drifting frost flakes, and an icy cyan bottom shimmer.
- **12s Display Duration:** Gives plenty of time to read live heating/chilling progress in rotation.
- **Playful Bubble Overlay (v4.2):** Pressing **Left**, **Select**, or **Right** triggers a directional rising bubble burst overlaid on the display without changing any live temperature data, while keeping the rotary **Knob** global.

---

## Installation

### 1. Clock Script Setup
1. Open your Awtrix clock web interface at `http://<your-clock-ip>/#/`.
2. Go to the **Scripts** tab and click **`+`** (New Script).
3. Name it `pool_spa`.
4. Copy and paste the contents of [`pool_spa.be`](pool_spa.be) into the editor.
5. Save (`Ctrl + S`) and toggle it active.

### 2. Home Assistant Automation Setup
This application listens on the MQTT topic `awtrix/pool_spa`.

Import or paste [`homeassistant_automation.yaml`](homeassistant_automation.yaml) into your Home Assistant automations:
- **Entities monitored:**
  - `water_heater.pool`
  - `water_heater.spa`
  - `switch.pool_pump`
  - `switch.spa_pump`
- **MQTT Topic:** `awtrix/pool_spa` (retained)
- **JSON Payload schema:**
  ```json
  {
    "pool": 62,
    "pool_target": 86,
    "pool_pump": true,
    "pool_heat": false,
    "spa": 98,
    "spa_target": 100,
    "spa_pump": false,
    "spa_heat": false
  }
  ```

---

## License
MIT
