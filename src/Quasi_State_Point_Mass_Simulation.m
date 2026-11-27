clc; clear; close all
%% 1. Data
data = readtable('DATA.xlsx','Sheet','Sheet1','VariableNamingRule','modify');
car = data(data.Vehicle_number==29,:);
trackData = readtable('DATA.xlsx','Sheet','My_Track');
track_L = trackData.Length;
track_R = trackData.Radius;

g = 9.81; ds = 0.5; Ebatt = 8.8*3.6e6;
GR = car.GearRatio;
if isnan(GR), GR = car.FinalDriveRatio; end
if isnan(car.Torque), car.Torque = car.Motor_maxTrq; end

%% 2. Track Points 
n = round(track_L/ds);
rad = [repelem(track_R, n)', track_R(end)];
N = length(rad);

%% 3. Speed Limits
vRPM = car.Motor_maxRPM*car.TyreRadius*2*pi/(60*GR);
vlim = vRPM*ones(1,N);
for i = find(rad > 0)
    vlim(i) = min(pureCornerSpeed(rad(i),car),vRPM);
end

%% 4. Forward & Backward
vf = zeros(1,N);
for i = 2:N
    a = longitudinalAccelerationLimit(vf(i-1),rad(i),car,GR,'accel');
    vf(i) = min(sqrt(max(0,vf(i-1)^2 + 2*a*ds)),vlim(i));
end

vb = zeros(1,N);
vb(N) = vlim(N);
for i = N-1:-1:1
    a = longitudinalAccelerationLimit(vb(i+1),rad(i),car,GR,'brake');
    vb(i) = min(sqrt(vb(i+1)^2 + 2*a*ds),vlim(i));
end

v = min([vf;vb;vlim]);

%% 5. Accelerations & Forces
ax = [0 diff(v.^2)/(2*ds)];
ax(1) = ax(2);
ay = zeros(1,N);
ay(rad > 0) = v(rad > 0).^2 ./ rad(rad > 0);

Fdown = 0.5*car.AirDensity*v.^2*car.CLA;
Fdrag = 0.5*car.AirDensity*v.^2*car.CDA;
Froll = car.mu_rolling_resistance*(car.Overall_mass_with_driver*g + Fdown);

%% 6. Motor & Power Quantities
RPM    = v*GR/car.TyreRadius*60/(2*pi);
omega  = RPM*2*pi/60;
Fdrive = max(0,car.Overall_mass_with_driver*ax + Fdrag + Froll);
Tcap   = min(car.Torque,car.Motor_maxPwr./max(omega,1e-9));
Tmotor = min(Fdrive*car.TyreRadius/GR,Tcap);
Twheel = Tmotor*GR;
Pmech  = Tmotor.*omega;
Pbat   = Pmech/car.efficiency;

%% 7. Time & Energy
DT = zeros(1,N);
DT(2:end) = 2*ds./max(v(1:end-1)+v(2:end),1e-9);
Paverage = zeros(1,N);
Paverage(2:end) = 0.5*(Pbat(1:end-1)+Pbat(2:end));
Eused = cumsum(Paverage.*DT);
DOC = min(1,Eused/Ebatt);
SOC = 1 - DOC;

%% 8. Results
fprintf('Lap time      = %.3f s\n',sum(DT));
fprintf('Max speed     = %.2f km/h\n',max(v)*3.6);
fprintf('Final SOC     = %.4f %%\n',100*SOC(end));
fprintf('Final DOC     = %.4f %%\n',100*DOC(end));
fprintf('Energy used   = %.4f kWh\n',Eused(end)/3.6e6);
fprintf('Torque range  = %.2f to %.2f N.m\n',min(Tmotor),max(Tmotor));
fprintf('Wheel torque  = %.2f to %.2f N.m\n',min(Twheel),max(Twheel));
fprintf('RPM range     = %.0f to %.0f rpm\n',min(RPM),max(RPM));
fprintf('Motor power   = %.2f to %.2f kW\n',min(Pmech)/1000,max(Pmech)/1000);
fprintf('Battery power = %.2f to %.2f kW\n',min(Pbat)/1000,max(Pbat)/1000);
fprintf('a_x           = %.2f g (accel) / %.2f g (brake)\n',max(ax)/g,min(ax)/g);
fprintf('a_y max       = %.2f g\n',max(ay)/g);
fprintf('Downforce max = %.1f N | Drag max = %.1f N\n',max(Fdown),max(Fdrag));

%% 9. Plots
x = (0:N-1)*ds;

% Speed Profile
figure
plot(x,vf*3.6,'b--',x,vb*3.6,'g--',x,v*3.6,'r','LineWidth',1.5); grid on
xline(cumsum(track_L),':k','HandleVisibility','off');
ylim([0 1.3*max(v*3.6)]);
xlabel('Distance [m]'); ylabel('Speed [km/h]'); title('Final Speed Profile')
legend('Fwd (G-G)','Bwd (G-G)','Final','Location','best')

% Accelerations vs Distance
figure
plot(x,ax/g,'b',x,ay/g,'r','LineWidth',1.5); grid on
xlabel('Distance [m]'); ylabel('Acceleration [g]'); legend('a_x','a_y')
title('Longitudinal and Lateral Acceleration')

% G-G Diagram
ay_max = max(max(ay),car.mu_lateral*g);
ay_grid = linspace(-ay_max,ay_max,500);
ax_gg_accel =  max(ax)*sqrt(max(0,1 - (ay_grid./ay_max).^2));
ax_gg_brake = -abs(min(ax))*sqrt(max(0,1 - (ay_grid./ay_max).^2));

figure
plot(ax_gg_accel/g,ay_grid/g,'b-',ax_gg_brake/g,ay_grid/g,'r-','LineWidth',1.5); hold on
plot(ax/g,ay/g,'k.',ax/g,-ay/g,'.','Color',[0.5 0.5 0.5],'MarkerSize',7);
xline(0,':k','HandleVisibility','off'); yline(0,':k','HandleVisibility','off');
grid on; axis equal
xlabel('a_x [g]'); ylabel('a_y [g]'); title('G-G Diagram (Friction Ellipse)')
legend('Accel Ellipse','Brake Ellipse','Track (+a_y)','Track (-a_y)','Location','best')

% Downforce & Drag
figure
plot(x,Fdown,'b',x,Fdrag,'r','LineWidth',1.5); grid on
xlabel('Distance [m]'); ylabel('Force [N]'); legend('Downforce','Drag')
title('Downforce and Drag Force')

% Motor Torque, Wheel Torque, RPM & Consumed Power
figure
subplot(4,1,1); plot(x,Tmotor,'LineWidth',1.5); grid on; ylabel('Motor T [N.m]')
subplot(4,1,2); plot(x,Twheel,'LineWidth',1.5); grid on; ylabel('Wheel T [N.m]')
subplot(4,1,3); plot(x,RPM,'LineWidth',1.5); grid on; ylabel('RPM')
subplot(4,1,4); plot(x,Pbat/1000,'b',x,Pmech/1000,'r--','LineWidth',1.5); grid on
xline(cumsum(track_L),':k','HandleVisibility','off');
xlabel('Distance [m]'); ylabel('Power [kW]');

% Battery SOC & DOC
figure
plot(x,100*DOC,'r',x,100*SOC,'b','LineWidth',1.5); grid on
xlabel('Distance [m]'); ylabel('DOC / SOC [%]'); legend('DOC','SOC')
title('Battery Discharge (No Regeneration)')

%% 10.Functions
function v = pureCornerSpeed(R,car)
m = car.Overall_mass_with_driver; g = 9.81;
muy = car.mu_lateral; rho = car.AirDensity; CLA = car.CLA;

syms v_sym positive
Fy     = m * v_sym^2 / R;                      % Centrifugal force
Fy_max = muy * (m*g + 0.5*rho*v_sym^2*CLA);    % Max lateral tire force

sol = solve(Fy == Fy_max, v_sym);              % Solve for v directly
v = double(sol(1));
end

function a = longitudinalAccelerationLimit(v,R,car,GR,mode)
m = car.Overall_mass_with_driver; g = 9.81;
rho = car.AirDensity; rt = car.TyreRadius;
mux = car.mu_longitudinal; muy = car.mu_lateral;

down = 0.5*rho*v^2*car.CLA;
Fz = m*g + down;

if strcmp(mode,'accel')
    FzDrive = m*g*car.CG_x_rear + down*car.COP_x_rear;
    omega = v*GR/rt;
    T = min(car.Torque,car.Motor_maxPwr/max(omega,1e-9));
    Fx0 = min(mux*FzDrive,T*GR/rt);
else
    Fx0 = mux*Fz;
end

if R > 0
    ay = v^2/R;
    Fy = m*ay;
    FyMax = muy*Fz;
    Fx = Fx0*sqrt(max(0,1-(Fy/FyMax)^2));
else
    Fx = Fx0;
end

Fdrag = 0.5*rho*v^2*car.CDA;
Froll = car.mu_rolling_resistance*Fz;

if strcmp(mode,'accel')
    a = max(0,(Fx-Fdrag-Froll)/m);
else
    a = (Fx+Fdrag+Froll)/m;
end
end