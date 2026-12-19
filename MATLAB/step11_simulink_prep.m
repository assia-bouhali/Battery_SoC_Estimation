%% STEP 11a - Préparation des signaux pour Simulink
% Simulink lit les signaux de MATLAB avec le bloc "From Workspace".
% Ce bloc demande une matrice à 2 colonnes : [temps, valeur],
% avec un temps qui commence à 0.
%
% À lancer AVANT d'ouvrir / simuler les modèles Simulink.

clc; clear; close all;

p = projectPaths();
load(p.matFile, 't', 'I', 'V', 'b_fir', 'b_iir', 'a_iir', 'capacity');

%% 1. Temps qui commence à 0 (pas d'échantillonnage Ts = 1 s)
Ts    = 1;
tS    = t - t(1);
Tstop = tS(end);            % durée de la simulation (s)

%% 2. Signaux pour les blocs "From Workspace"
% Comme dans step06, on filtre (V - V0) puis on rajoute V0 (bloc Bias) :
% ainsi le filtre ne démarre pas de 0 V.
V0   = V(1);
simV = [tS, V - V0];        % entrée du modèle de filtrage
simI = [tS, I];             % entrée du modèle de Coulomb

%% 3. Gain du comptage de Coulomb
% SoC (%) = SoC0 + somme de I*dt / 3600 / capacité * 100
Kcc  = 100 / (3600 * capacity);
SoC0 = 0;                   % SoC initial (%), comme dans step08

disp('Signaux prêts pour Simulink :');
disp(['  simV, simI : ' num2str(length(tS)) ' échantillons, Ts = 1 s']);
disp(['  Tstop = ' num2str(Tstop) ' s,  V0 = ' num2str(V0, '%.4f') ' V']);
disp(['  Kcc = ' num2str(Kcc, '%.6f') ' %/(A.s),  SoC0 = ' num2str(SoC0) ' %']);
