# Quasi-Steady-State (QSS) Point-Mass Lap Time Simulation

![MATLAB](https://img.shields.io/badge/MATLAB-Vehicle_Dynamics-0076A8?style=for-the-badge&logo=mathworks&logoColor=white)
![Formula Student](https://img.shields.io/badge/Formula_Student-EV_Performance-DC2626?style=for-the-badge)
![License](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)

A **Quasi-Steady-State (QSS) Point-Mass Lap Time Simulator** developed in **MATLAB** to evaluate electric race car performance, powertrain energy consumption, and aerodynamic trade-offs across discretized track segments.

---

## Simulation Methodology & Physics Model

The solver discretizes the track into uniform distance steps ($\Delta s = 0.5\text{ m}$) and computes the maximum feasible velocity profile using a **Forward–Backward Integration** scheme coupled with a **G-G Friction Ellipse**:

1. **Pure Cornering & Mechanical Speed Envelope ($v_{\lim}$):**
   * Solves the lateral force equilibrium on curved segments ($R > 0$) where tire grip scales dynamically with aerodynamic downforce:
     $$\frac{m v^2}{R} = \mu_y \left(m g + \frac{1}{2} \rho v^2 C_L A\right)$$
   * Caps maximum straight-line velocity at the motor's mechanical RPM limit ($v_{\text{RPM}}$).

2. **Combined-Slip Acceleration & Braking (G-G Diagram):**
   * Executes a **Forward Pass** ($v_f$) from standstill and a **Backward Pass** ($v_b$) from corner exit limits, constraining available longitudinal tire force $F_x$ under lateral cornering load $F_y$:
     $$F_x = F_{x,0} \sqrt{1 - \left(\frac{F_y}{F_{y,\max}}\right)^2}$$
   * Incorporates longitudinal weight/aero distribution (`CG_x_rear`, `COP_x_rear`), motor torque-vs-power saturation limits, aerodynamic drag, and rolling resistance.

3. **Powertrain & Battery State Tracking:**
   * Computes instantaneous motor/wheel torque, motor RPM, mechanical & electrical power, cumulative energy consumption ($E_{\text{used}}$), Depth of Charge (`DOC`), and State of Charge (`SOC`) across an $8.8\text{ kWh}$ battery pack.

---

## Multi-Vehicle Benchmark & Gear Ratio Optimization

Using the simulator, three EV configurations (**Vehicles 26, 27, and 29**) were benchmarked on the same track layout[cite: 21, 26]:

| Performance Metric | Vehicle 26 | Vehicle 27 | Vehicle 29 (Baseline) | Vehicle 29 (Optimized GR) |
| :--- | :---: | :---: | :---: | :---: |
| **Total Mass (with Driver)** | $368.0\text{ kg}$ | $368.0\text{ kg}$ | $328.5\text{ kg}$ | $328.5\text{ kg}$ |
| **Gear Ratio ($GR$)** | $5.0$ | $4.0$ | $3.5$ | **$5.0$** |
| **Peak Wheel Torque** | $600.0\text{ N}\cdot\text{m}$ | $640.0\text{ N}\cdot\text{m}$ | $420.0\text{ N}\cdot\text{m}$ | **$600.0\text{ N}\cdot\text{m}$** |
| **Lap Time** | $25.481\text{ s}$ | $25.325\text{ s}$ | $26.391\text{ s}$ | **$25.206\text{ s}$** |
| **Max Speed** | $86.71\text{ km/h}$ | $89.81\text{ km/h}$ | $81.40\text{ km/h}$ | — |
| **Max Accel / Brake ($a_x$)** | $+0.71g / -2.28g$ | $+0.76g / -2.22g$ | $+0.50g / -2.22g$ | **$+0.72g / -2.22g$** |
| **Max Lateral Grip ($a_y$)** | $1.20g$ | $1.20g$ | $1.28g$ | $1.28g$ |
| **Energy Consumed / Lap** | $0.1083\text{ kWh}$ | $0.1117\text{ kWh}$ | $0.0720\text{ kWh}$ | **$0.0816\text{ kWh}$** |

### Key Engineering Finding
* **Vehicle 29** features the lowest mass ($328.5\text{ kg}$), highest drivetrain efficiency ($95\%$), and superior aerodynamic efficiency ($L/D = 3.33$), cutting energy consumption by **35.5%** compared to Vehicle 27.
* However, its tall baseline gear ratio ($GR = 3.5$) underutilized the motor's RPM band ($29.8\%$), limiting launch acceleration. Increasing $GR$ from **$3.5 \rightarrow 5.0$** without changing the motor doubled wheel torque to $600\text{ N}\cdot\text{m}$, dropping lap time to **$25.206\text{ s}$** (fastest overall) while still saving **27% energy** vs. Vehicle 27.

---

## Simulation Telemetry & Plots

| Final Speed Profile (Fwd/Bwd Envelope) | Longitudinal & Lateral Acceleration ($a_x, a_y$) |
| :---: | :---: |
| ![Speed Profile](assets/speed_profile.png) | ![Accelerations](assets/accelerations.png) |

| G-G Diagram (Friction Ellipse) | Aerodynamic Downforce & Drag |
| :---: | :---: |
| ![G-G Diagram](assets/gg_diagram.png) | ![Aero Forces](assets/aero_forces.png) |

| Powertrain Telemetry (Torque, RPM, Power) | Battery Discharge (`SOC` / `DOC`) |
| :---: | :---: |
| ![Powertrain](assets/powertrain_telemetry.png) | ![Battery SOC](assets/battery_soc.png) |

---

## Input Data Schema (`DATA.xlsx`)
To run `src/Quasi_State_Point_Mass_Simulation.m`, provide an Excel workbook with two sheets:
* **`Sheet1` (Vehicle Parameters):** `Vehicle_number`, `Overall_mass_with_driver`, `GearRatio`, `TyreRadius`, `Motor_maxTrq`, `Motor_maxPwr`, `Motor_maxRPM`, `efficiency`, `mu_longitudinal`, `mu_lateral`, `mu_rolling_resistance`, `AirDensity`, `CLA`, `CDA`, `CG_x_rear`, `COP_x_rear`.
* **`My_Track` (Track Discretization):** `Length` [m] and `Radius` [m] (`0` for straight segments)[cite: 30].
