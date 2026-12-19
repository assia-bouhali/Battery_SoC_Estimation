%% STEP 11b - Comparaison Simulink / MATLAB
% Lance les 2 modèles Simulink, puis compare leurs sorties avec les
% résultats MATLAB (step06 pour le filtrage, step08 pour le SoC).
% Si l'écart est presque 0, Simulink et MATLAB font exactement le même calcul.
%
% Modèles attendus dans le dossier Simulink/ :
%   step11_filtrage.slx : sorties To Workspace "Vfir_sl" et "Viir_sl"
%   step11_coulomb.slx  : sortie  To Workspace "SoC_sl"

step11_simulink_prep;       % prépare simV, simI, Kcc, ... (et fait clear)

addpath(fullfile(p.root, 'Simulink'));

%% 1. Simulation des deux modèles
outF = sim('step11_filtrage');
outC = sim('step11_coulomb');

Vfir_sl = outF.get('Vfir_sl');
Viir_sl = outF.get('Viir_sl');
SoC_sl  = outC.get('SoC_sl');

%% 2. Mêmes calculs dans MATLAB
Vfir_m = filter(b_fir, 1,     V - V0) + V0;     % comme step06
Viir_m = filter(b_iir, a_iir, V - V0) + V0;
load(p.matFile, 'SoC_ref');                     % SoC de step08

%% 3. Écarts
disp(' ');
disp('===== ÉCART MAXIMAL SIMULINK / MATLAB =====');
disp(['FIR : ' num2str(max(abs(Vfir_sl - Vfir_m)), '%.2e') ' V']);
disp(['IIR : ' num2str(max(abs(Viir_sl - Viir_m)), '%.2e') ' V']);
disp(['SoC : ' num2str(max(abs(SoC_sl  - SoC_ref)), '%.2e') ' %']);

%% 4. Figure
tH = tS / 3600;
fig = figure('Name', 'Simulink vs MATLAB');

subplot(2,1,1);
plot(tH, V, 'Color', [0.7 0.7 0.7]); hold on;
plot(tH, Vfir_m, 'b', 'LineWidth', 2);
plot(tH, Vfir_sl, 'c--', 'LineWidth', 1.2);
plot(tH, Viir_m, 'r', 'LineWidth', 2);
plot(tH, Viir_sl, 'y--', 'LineWidth', 1.2);
grid on; xlim([0 tH(end)]);
xlabel('Temps (h)'); ylabel('Tension (V)');
title('Filtrage de la tension : Simulink (pointillés) et MATLAB (traits pleins)');
legend('Brut', 'FIR MATLAB', 'FIR Simulink', 'IIR MATLAB', 'IIR Simulink', ...
       'Location', 'southwest');

subplot(2,1,2);
plot(tH, SoC_ref, 'b', 'LineWidth', 2); hold on;
plot(tH, SoC_sl, 'g--', 'LineWidth', 1.2);
grid on; xlim([0 tH(end)]);
xlabel('Temps (h)'); ylabel('SoC (%)');
title('Comptage de Coulomb : Simulink et MATLAB');
legend('MATLAB (step08)', 'Simulink', 'Location', 'northeast');

drawnow;
exportgraphics(fig, fullfile(p.figures, 'step11_simulink_vs_matlab.png'), 'Resolution', 150);
