%% STEP 02 - Visualisation des signaux de l'essai dynamique
% But : tracer tension, courant et température en fonction du temps
% pour voir à quoi ressemblent les signaux avant tout traitement.
% (L'analyse fréquentielle - FFT, spectrogramme - viendra à l'étape suivante.)

clc; clear; close all;

%% 1. Chargement des données (créées par step01_data_import)
p = projectPaths();
load(p.matFile, 'cellID', 'dyn');

% Temps en heures : plus lisible que des dizaines de milliers de secondes
tHours = dyn.time / 3600;

%% 2. Les trois signaux sur une même figure, avec le même axe du temps
fig = figure('Name', 'Signaux dynamiques');
tl  = tiledlayout(3, 1, 'TileSpacing', 'compact');

ax1 = nexttile;
plot(tHours, dyn.voltage, 'b', 'LineWidth', 1);
ylabel('Tension (V)');
title('Tension');
grid on;

ax2 = nexttile;
plot(tHours, dyn.current, 'r', 'LineWidth', 1);
ylabel('Courant (A)');
title('Courant (> 0 : charge, < 0 : décharge)');
grid on;

ax3 = nexttile;
% Orange plutôt que noir : reste lisible sur fond clair ET sur fond sombre
plot(tHours, dyn.temperature, 'Color', [0.85 0.33 0.10], 'LineWidth', 1);
ylabel('Température (°C)');
xlabel('Temps (h)');
title('Température');
grid on;

% Zoomer sur un graphe zoome les trois en même temps
linkaxes([ax1 ax2 ax3], 'x');
xlim(ax1, [0 max(tHours)]);   % l'axe s'arrête à la fin des données (pas à 12 h)

title(tl, ['Essai dynamique DST / US06 / FUDS - cellule ' cellID]);

%% 3. Sauvegarde de la figure (pour le rapport)
outFile = fullfile(p.figures, 'step02_dynamic_signals.png');
exportgraphics(fig, outFile, 'Resolution', 150);
fprintf('Figure sauvegardée : %s\n', outFile);
