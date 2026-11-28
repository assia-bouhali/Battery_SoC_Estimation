%% STEP 04 - Analyse de l'essai OCV (périodes de repos)
% OCV = Open Circuit Voltage = tension de la batterie au repos (courant nul).
% Quand le courant est nul assez longtemps, la tension se stabilise :
% c'est cette tension stable qui est liée à l'état de charge (SoC).
%
% But de cette étape :
%   1. Trouver les instants où le courant est quasi nul (repos).
%   2. Découper ces instants en périodes de repos.
%   3. Vérifier que la tension est bien stable à la fin de chaque repos.

clc; clear; close all;

%% 1. Chargement des données (créées par step01_data_import)
p = projectPaths();
load(p.matFile, 'cellID', 'ocv');

ocvTime    = ocv.time;
ocvVoltage = ocv.voltage;
ocvCurrent = ocv.current;

%% 2. Détection des mesures au repos
% On considère la batterie au repos si |I| <= 10 mA.
% (0 exact est trop strict : le capteur a toujours un petit bruit.)
restThreshold = 0.01;   % A

restIndex = abs(ocvCurrent) <= restThreshold;   % vecteur logique (true = repos)

restVoltage = ocvVoltage(restIndex);
restTime    = ocvTime(restIndex);

fprintf('===== CELLULE %s - ESSAI OCV =====\n', cellID);
fprintf('Mesures totales      : %d\n', numel(ocvCurrent));
fprintf('Mesures au repos     : %d (%.1f %%)\n', sum(restIndex), 100 * mean(restIndex));
fprintf('Tension au repos     : de %.4f V à %.4f V\n', min(restVoltage), max(restVoltage));

%% 3. Figures : courant, tension, et points de repos
fig1 = figure('Name', 'Essai OCV');
tiledlayout(2, 1, 'TileSpacing', 'compact');

nexttile;
plot(ocvTime / 3600, ocvCurrent, 'b');
ylabel('Courant (A)');
title('Essai OCV - Courant');
grid on;

nexttile;
plot(ocvTime / 3600, ocvVoltage, 'b');
hold on;
plot(restTime / 3600, restVoltage, 'r.', 'MarkerSize', 6);
hold off;
xlabel('Temps (h)');
ylabel('Tension (V)');
title('Essai OCV - Tension (rouge : mesures au repos)');
legend('Tension', 'Repos', 'Location', 'best');
grid on;

exportgraphics(fig1, fullfile(p.figures, 'step04_ocv_test.png'), 'Resolution', 150);

%% 4. Découpage en périodes de repos
% diff sur le vecteur logique : +1 = début d'un repos, -1 = fin d'un repos.
% On ajoute un 0 au début et à la fin pour détecter aussi un repos
% qui commence au premier échantillon ou finit au dernier.
edges     = diff([0; restIndex; 0]);
restStart = find(edges ==  1);
restEnd   = find(edges == -1) - 1;

restDuration = ocvTime(restEnd) - ocvTime(restStart);   % s

fprintf('\n===== PÉRIODES DE REPOS =====\n');
fprintf('Nombre de périodes : %d\n', numel(restDuration));
fprintf('Durée min / max / moyenne / médiane : %.0f / %.0f / %.0f / %.0f s\n', ...
    min(restDuration), max(restDuration), mean(restDuration), median(restDuration));

%% 5. Périodes de repos valides
% Une "période" de durée nulle (un seul échantillon où le courant passe par 0)
% n'est pas un vrai repos : on l'élimine.
validRest     = restDuration > 0;
validStart    = restStart(validRest);
validEnd      = restEnd(validRest);
validDuration = restDuration(validRest);

restEndVoltage = ocvVoltage(validEnd);   % tension à la fin de chaque repos

validRestTable = table(validStart, validEnd, validDuration, restEndVoltage, ...
    'VariableNames', {'StartIndex', 'EndIndex', 'Duration_s', 'EndVoltage_V'});

disp('===== PÉRIODES DE REPOS VALIDES =====');
disp(validRestTable);

%% 6. Stabilité de la tension (10 dernières minutes de chaque repos)
% Si la tension varie très peu à la fin du repos, elle est stabilisée
% et peut être utilisée comme vraie OCV.
% (Si un repos dure moins de 10 min, on prend tout le repos.)
numPeriods       = numel(validStart);
meanVoltage      = zeros(numPeriods, 1);
stdVoltage       = zeros(numPeriods, 1);
voltageVariation = zeros(numPeriods, 1);

for k = 1:numPeriods
    idx = validStart(k):validEnd(k);
    t = ocvTime(idx);
    v = ocvVoltage(idx);

    last10 = t >= (t(end) - 600);   % 600 s = 10 min
    vLast10 = v(last10);

    meanVoltage(k)      = mean(vLast10);
    stdVoltage(k)       = std(vLast10);
    voltageVariation(k) = max(vLast10) - min(vLast10);
end

stabilityTable = table(validStart, meanVoltage, stdVoltage, voltageVariation, ...
    'VariableNames', {'StartIndex', 'MeanVoltage_V', 'StdVoltage_V', 'Variation_V'});

disp('===== STABILITÉ DE LA TENSION - 10 DERNIÈRES MINUTES =====');
disp(stabilityTable);

writetable(stabilityTable, fullfile(p.metrics, 'step04_rest_stability.csv'));

%% 7. Courbe de tension pendant chaque repos
% 'flow' adapte automatiquement le nombre de cases au nombre de périodes
% (avant : tiledlayout(3,1) plantait s'il y avait plus de 3 périodes).
fig2 = figure('Name', 'Repos');
tl = tiledlayout('flow', 'TileSpacing', 'compact');

for k = 1:numPeriods
    nexttile;
    idx = validStart(k):validEnd(k);
    plot((ocvTime(idx) - ocvTime(idx(1))) / 60, ocvVoltage(idx), 'b');
    title(sprintf('Repos %d', k));
    xlabel('Temps depuis le début (min)');
    ylabel('Tension (V)');
    grid on;
end

title(tl, 'Tension de la batterie pendant les périodes de repos');
exportgraphics(fig2, fullfile(p.figures, 'step04_rest_periods.png'), 'Resolution', 150);

fprintf('\nFigures et tableaux sauvegardés dans Results/.\n');
