%% STEP 01 - Import des données batterie
% Données : CALCE (University of Maryland), cellule LiFePO4 A123, 25 °C
%   - Essai OCV       : charge/décharge à faible courant -> courbe tension/SoC
%   - Essai dynamique : profils de conduite DST, US06, FUDS -> test de l'estimation
%
% But de cette étape :
%   1. Lire les fichiers Excel UNE SEULE fois (c'est lent).
%   2. Garder uniquement les colonnes utiles, avec des noms clairs.
%   3. Sauvegarder le résultat dans Dataset/battery_data.mat.
%      Les étapes suivantes rechargent ce .mat (rapide) : chaque script
%      peut alors être lancé SEUL, sans dépendre du workspace.

clc; clear; close all;

%% 1. Choix de la cellule
% Deux cellules sont disponibles : 'A1-007' et 'A1-008'.
% On développe avec A1-007 ; A1-008 servira plus tard à valider la méthode.
cellID = 'A1-007';

%% 2. Chemins des fichiers
p = projectPaths();

ocvFile     = fullfile(p.data, 'OCV_25C', ...
    [cellID '-OCV-25-20120905.xlsx']);
dynamicFile = fullfile(p.data, 'Dynamic_25C', ...
    [cellID '-DST-US06-FUDS-25-20120827.xlsx']);

%% 3. Lecture des fichiers Excel
% Remarque : le nom de la feuille change selon la cellule
% ('Channel_1-006' pour A1-007, 'Channel_1-005' pour A1-008).
% La fonction readChannelSheet (en bas du fichier) la trouve automatiquement.
disp('Lecture des fichiers Excel (peut prendre un peu de temps)...');

ocvTable     = readChannelSheet(ocvFile);
dynamicTable = readChannelSheet(dynamicFile);

%% 4. Extraction des colonnes utiles (par leur NOM, pas par leur numéro)
% Utiliser le nom de la colonne est plus lisible et évite les erreurs
% si l'ordre des colonnes change.
% readtable renvoie déjà des nombres : aucune conversion n'est nécessaire.

dyn.time        = dynamicTable.("Test_Time(s)");       % s
dyn.current     = dynamicTable.("Current(A)");         % A  (>0 charge, <0 décharge)
dyn.voltage     = dynamicTable.("Voltage(V)");         % V
dyn.temperature = dynamicTable.("Temperature (C)_1");  % °C

ocv.time        = ocvTable.("Test_Time(s)");
ocv.current     = ocvTable.("Current(A)");
ocv.voltage     = ocvTable.("Voltage(V)");
ocv.temperature = ocvTable.("Temperature (C)_1");

%% 5. Affichage de contrôle
fprintf('\n===== CELLULE %s =====\n', cellID);
fprintf('Essai OCV       : %d échantillons, %d colonnes dans Excel\n', ...
    height(ocvTable), width(ocvTable));
fprintf('Essai dynamique : %d échantillons, %d colonnes dans Excel\n', ...
    height(dynamicTable), width(dynamicTable));

disp('===== COLONNES DISPONIBLES (essai dynamique) =====');
disp(dynamicTable.Properties.VariableNames');

disp('===== 10 PREMIÈRES LIGNES (colonnes gardées) =====');
disp(table(dyn.time(1:10), dyn.current(1:10), dyn.voltage(1:10), ...
    dyn.temperature(1:10), 'VariableNames', ...
    {'Time_s', 'Current_A', 'Voltage_V', 'Temperature_C'}));

%% 6. Sauvegarde
save(p.matFile, 'cellID', 'dyn', 'ocv');
fprintf('Données sauvegardées dans : %s\n', p.matFile);


%% ===== Fonction locale =====
function T = readChannelSheet(file)
% Lit la feuille de mesures dont le nom commence par "Channel_".
    sheets = sheetnames(file);
    sheet  = sheets(startsWith(sheets, "Channel_") & sheets ~= "Channel_Chart");
    T = readtable(file, 'Sheet', sheet(1), 'VariableNamingRule', 'preserve');
end
