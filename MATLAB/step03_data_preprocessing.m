%% STEP 03 - Contrôle de la qualité des données (essai dynamique)
% But : vérifier que les données sont exploitables AVANT de les traiter :
%   valeurs manquantes, valeurs aberrantes, ordre du temps,
%   et période d'échantillonnage (indispensable pour la FFT plus tard).

clc; clear; close all;

%% 1. Chargement des données (créées par step01_data_import)
p = projectPaths();
load(p.matFile, 'cellID', 'dyn');

time        = dyn.time;
voltage     = dyn.voltage;
current     = dyn.current;
temperature = dyn.temperature;

fprintf('===== CELLULE %s - ESSAI DYNAMIQUE =====\n', cellID);

%% 2. Valeurs manquantes (NaN)
disp('===== VALEURS MANQUANTES =====');
fprintf('Temps       : %d\n', sum(isnan(time)));
fprintf('Tension     : %d\n', sum(isnan(voltage)));
fprintf('Courant     : %d\n', sum(isnan(current)));
fprintf('Température : %d\n', sum(isnan(temperature)));

%% 3. Taille et durée
disp('===== DIMENSIONS =====');
fprintf('Nombre d''échantillons : %d\n', numel(time));
fprintf('Durée de l''essai      : %.0f s (%.2f h)\n', ...
    time(end) - time(1), (time(end) - time(1)) / 3600);

%% 4. Statistiques (min / max / moyenne) dans un tableau lisible
disp('===== STATISTIQUES =====');
stats = table( ...
    [min(voltage);     min(current);     min(temperature)], ...
    [max(voltage);     max(current);     max(temperature)], ...
    [mean(voltage);    mean(current);    mean(temperature)], ...
    'VariableNames', {'Min', 'Max', 'Moyenne'}, ...
    'RowNames', {'Tension (V)', 'Courant (A)', 'Température (°C)'});
disp(stats);

%% 5. Ordre du temps et échantillonnage
dt = diff(time);   % écart entre deux mesures successives (s)

disp('===== TEMPS ET ÉCHANTILLONNAGE =====');
fprintf('Écarts de temps négatifs : %d\n', sum(dt < 0));
fprintf('Instants dupliqués       : %d\n', sum(dt == 0));
fprintf('Période d''échantillonnage : min %.3f s | médiane %.3f s | max %.3f s\n', ...
    min(dt), median(dt), max(dt));
fprintf('=> Fréquence d''échantillonnage typique Fs = %.3f Hz\n', 1 / median(dt));
% Si min et max sont très différents de la médiane, l'échantillonnage
% n'est pas régulier : il faudra ré-échantillonner avant la FFT.

%% 6. Valeurs physiquement impossibles
disp('===== VALEURS INVALIDES =====');
fprintf('Tension <= 0 V          : %d\n', sum(voltage <= 0));
fprintf('Température < 0 °C      : %d\n', sum(temperature < 0));

%% 7. Sauvegarde du tableau de statistiques (pour le rapport)
outFile = fullfile(p.metrics, 'step03_statistics.csv');
writetable(stats, outFile, 'WriteRowNames', true);
fprintf('\nStatistiques sauvegardées : %s\n', outFile);

disp('===== CONTRÔLE TERMINÉ =====');
