%% STEP 07 - Courbe OCV = f(SoC) à partir de l'essai OCV
% Idée (vue à step04) :
%   Pendant l'essai OCV, la batterie est déchargée puis rechargée avec un
%   courant TRÈS faible (0,05 A, pendant ~21 h). À ce courant, la tension
%   mesurée est presque égale à l'OCV (tension à vide).
%
% Méthode :
%   1. Prendre la décharge lente (de 100 % à 0 %) et la charge lente (de 0 % à 100 %).
%   2. Calculer le SoC à chaque instant en intégrant le courant (charge en Ah).
%   3. Tracer la tension en fonction du SoC.
%   4. OCV = moyenne des courbes de charge et de décharge
%      (la différence entre les deux s'appelle l'HYSTÉRÉSIS).

clc; clear; close all;

%% 1. Chargement de l'essai OCV (créé par step01)
p = projectPaths();
load(p.matFile, 'ocv');

t = ocv.time;       % s
I = ocv.current;    % A
V = ocv.voltage;    % V

%% 2. Sélection de la décharge lente et de la charge lente
% Décharge : courant ≈ -0,05 A, entre 3 h et 25 h (vu sur la figure de step04)
% Charge   : courant ≈ +0,05 A, entre 25 h et 47 h
% La fenêtre de temps évite de prendre des points isolés ailleurs dans l'essai.
idxDis = (I > -0.06) & (I < -0.04) & (t > 3*3600)  & (t < 25*3600);
idxCh  = (I >  0.04) & (I <  0.06) & (t > 25*3600) & (t < 47*3600);

tDis = t(idxDis);  IDis = I(idxDis);  VDis = V(idxDis);
tCh  = t(idxCh);   ICh  = I(idxCh);   VCh  = V(idxCh);

%% 3. Charge électrique échangée (intégrale du courant)
% cumtrapz(t, I) = intégrale cumulée du courant dans le temps (en A.s).
% On divise par 3600 pour avoir des A.h.
% On intègre dans le TEMPS (et non une simple somme) car le pas n'est pas constant.
QDis = cumtrapz(tDis, abs(IDis)) / 3600;   % Ah sortis depuis le début de la décharge
QCh  = cumtrapz(tCh,  abs(ICh))  / 3600;   % Ah entrés depuis le début de la charge

capaDis = QDis(end);    % capacité totale mesurée en décharge
capaCh  = QCh(end);     % capacité totale mesurée en charge

disp('===== CAPACITÉ DE LA BATTERIE =====');
disp(['Décharge lente : ' num2str(capaDis, '%.4f') ' Ah  (de ' ...
      num2str(tDis(1)/3600, '%.1f') ' h à ' num2str(tDis(end)/3600, '%.1f') ' h)']);
disp(['Charge lente   : ' num2str(capaCh, '%.4f') ' Ah  (de ' ...
      num2str(tCh(1)/3600, '%.1f') ' h à ' num2str(tCh(end)/3600, '%.1f') ' h)']);

%% 4. SoC à chaque instant (en %)
% Décharge : on part de 100 % et on retire la charge sortie.
% Charge   : on part de 0 % et on ajoute la charge entrée.
SoCDis = 100 - QDis / capaDis * 100;
SoCCh  =       QCh  / capaCh  * 100;

%% 5. Les deux courbes sur une grille commune de SoC (0, 1, 2, ..., 100 %)
% interp1 lit la tension correspondant à chaque valeur de SoC de la grille.
% Pour la décharge, le SoC diminue : on retourne les vecteurs (flip)
% pour qu'il soit croissant, comme interp1 le préfère.
SoCGrid = (0:1:100)';

VDisGrid = interp1(flip(SoCDis), flip(VDis), SoCGrid);
VChGrid  = interp1(SoCCh, VCh, SoCGrid);

OCV        = (VDisGrid + VChGrid) / 2;     % courbe OCV = moyenne
hysteresis = VChGrid - VDisGrid;           % écart charge - décharge (V)

%% 6. Figure : tension en fonction du SoC
fig1 = figure;

subplot(2, 1, 1);
plot(SoCGrid, VDisGrid, 'b', 'LineWidth', 1.2);
hold on;
plot(SoCGrid, VChGrid, 'r', 'LineWidth', 1.2);
plot(SoCGrid, OCV, 'g', 'LineWidth', 2);
hold off;
xlabel('SoC (%)');
ylabel('Tension (V)');
legend('Décharge lente', 'Charge lente', 'OCV (moyenne)', 'Location', 'southeast');
title('Courbe OCV = f(SoC)');
grid on;

subplot(2, 1, 2);
plot(SoCGrid, hysteresis * 1000, 'm', 'LineWidth', 1.2);
ylim([0 150]);                  % les bords (0 % et 100 %) sortent du cadre
xlabel('SoC (%)');
ylabel('Hystérésis (mV)');
title('Écart entre charge et décharge');
grid on;

drawnow;
exportgraphics(fig1, fullfile(p.figures, 'step07_ocv_soc_curve.png'));

%% 7. Quelques valeurs de la courbe
disp(' ');
disp('===== COURBE OCV (tous les 10 %) =====');
tableOCV = table(SoCGrid(1:10:end), OCV(1:10:end), hysteresis(1:10:end)*1000, ...
    'VariableNames', {'SoC_pourcent', 'OCV_V', 'Hysteresis_mV'});
disp(tableOCV);

% Pente sur le plateau (entre 20 % et 80 %) : combien de mV pour 1 % de SoC ?
pente = (OCV(81) - OCV(21)) / 60 * 1000;     % OCV(81) = valeur à 80 %
disp(['Pente du plateau (20 % -> 80 %) : ' num2str(pente, '%.2f') ' mV par % de SoC']);
disp(['=> une erreur de 10 mV sur la tension = environ ' ...
      num2str(10 / pente, '%.0f') ' % d''erreur sur le SoC']);

%% 8. Sauvegarde
capacity = capaDis;     % capacité utilisée dans la suite (Ah)
save(p.matFile, 'SoCGrid', 'OCV', 'capacity', '-append');
writetable(table(SoCGrid, OCV, 'VariableNames', {'SoC_pourcent', 'OCV_V'}), ...
    fullfile(p.metrics, 'step07_ocv_soc_curve.csv'));
disp(' ');
disp('Courbe OCV et capacité sauvegardées dans battery_data.mat');
