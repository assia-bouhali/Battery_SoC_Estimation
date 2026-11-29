%% STEP 08 - Estimation du SoC par comptage de Coulomb
% Idée : le SoC change de la quantité de charge qui entre ou sort.
%
%   SoC(t) = SoC(0) + (1 / Capacité) * intégrale de I(t) dt
%
%   - I > 0 (charge)    -> le SoC monte
%   - I < 0 (décharge)  -> le SoC descend
%   - Capacité = 1,064 Ah, mesurée à step07
%
% Ensuite, on montre les DEUX défauts de cette méthode :
%   1. si le SoC de départ est faux, l'erreur reste pour toujours ;
%   2. si le capteur de courant a un petit décalage, l'erreur grandit avec le temps.

clc; clear; close all;

%% 1. Chargement (signaux à 1 Hz de step05, capacité de step07)
p = projectPaths();
load(p.matFile, 't', 'I', 'V', 'capacity');

tH = t / 3600;     % temps en heures (pour les figures)

%% 2. SoC de départ
% step01 a montré qu'au tout début de l'essai, la batterie est déchargée
% jusqu'à 2,0 V (tension minimale) en 24 s : elle est donc vide -> SoC = 0 %.
SoC0 = 0;          % %

%% 3. Comptage de Coulomb
% cumtrapz(t, I) = intégrale cumulée du courant (A.s)
% / 3600         -> A.h
% / capacity     -> fraction de la capacité
% * 100          -> pourcentage
SoC_cc = SoC0 + cumtrapz(t, I) / 3600 / capacity * 100;

%% 4. Vérification avec des points connus
% Fin de chaque profil = tension à 2,0 V = batterie vide -> le SoC doit valoir ~0 %.
% (Débuts et fins des profils : mêmes valeurs qu'à step05, en heures.)
profileNames = {'DST', 'US06', 'FUDS'};
profileStart = [1.33, 4.68, 7.91];
profileEnd   = [3.43, 6.69, 10.04];

disp('===== VÉRIFICATION DU COMPTAGE DE COULOMB =====');
for k = 1:3
    [~, iStart] = min(abs(tH - profileStart(k)));   % indice le plus proche
    [~, iEnd]   = min(abs(tH - profileEnd(k)));
    disp([profileNames{k} ' : SoC au début = ' num2str(SoC_cc(iStart), '%.1f') ...
          ' %,  SoC à la fin (batterie vide) = ' num2str(SoC_cc(iEnd), '%.1f') ' %']);
end

%% 5. Figure : SoC et tension
fig1 = figure;

subplot(2, 1, 1);
plot(tH, SoC_cc, 'b', 'LineWidth', 1.2);
yline(0, 'k--');
yline(100, 'k--');
xlim([0 max(tH)]);
ylim([-10 110]);
xlabel('Temps (h)');
ylabel('SoC (%)');
title('SoC estimé par comptage de Coulomb');
grid on;

subplot(2, 1, 2);
plot(tH, V, 'Color', [0.85 0.33 0.10]);
xlim([0 max(tH)]);
xlabel('Temps (h)');
ylabel('Tension (V)');
title('Tension mesurée (pour comparaison)');
grid on;

drawnow;
exportgraphics(fig1, fullfile(p.figures, 'step08_coulomb_counting.png'));

%% 6. Défaut n°1 : SoC de départ faux
% On imagine qu'on ne sait pas que la batterie est vide et qu'on démarre à 30 %.
SoC_mauvaisDepart = 30 + cumtrapz(t, I) / 3600 / capacity * 100;

%% 7. Défaut n°2 : capteur de courant décalé
% Un capteur réel a souvent un petit décalage (offset). Ici : +10 mA.
% C'est très peu (1 % du courant de charge), mais on l'intègre pendant 10 h.
offset = 0.010;    % A
SoC_offset = SoC0 + cumtrapz(t, I + offset) / 3600 / capacity * 100;

fig2 = figure;
plot(tH, SoC_cc, 'b', 'LineWidth', 1.2);
hold on;
plot(tH, SoC_mauvaisDepart, 'r', 'LineWidth', 1.2);
plot(tH, SoC_offset, 'm', 'LineWidth', 1.2);
hold off;
yline(0, 'k--');
yline(100, 'k--');
xlim([0 max(tH)]);
xlabel('Temps (h)');
ylabel('SoC (%)');
legend('Correct (départ 0 %)', 'Départ faux (30 %)', 'Capteur décalé (+10 mA)', ...
       'Location', 'southoutside', 'Orientation', 'horizontal');
title('Les deux défauts du comptage de Coulomb');
grid on;

drawnow;
exportgraphics(fig2, fullfile(p.figures, 'step08_coulomb_errors.png'));

disp(' ');
disp('===== DÉFAUTS =====');
disp(['Départ faux       : erreur à la fin = ' ...
      num2str(SoC_mauvaisDepart(end) - SoC_cc(end), '%.1f') ' % (elle ne diminue jamais)']);
disp(['Capteur +10 mA    : erreur à la fin = ' ...
      num2str(SoC_offset(end) - SoC_cc(end), '%.1f') ' % (elle grandit avec le temps)']);

%% 8. Sauvegarde : ce SoC servira de RÉFÉRENCE pour tester le filtre de Kalman
SoC_ref = SoC_cc;
save(p.matFile, 'SoC_ref', '-append');
disp(' ');
disp('SoC de référence sauvegardé dans battery_data.mat');
