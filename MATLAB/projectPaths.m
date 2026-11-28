function p = projectPaths()
%PROJECTPATHS  Renvoie les chemins des dossiers du projet.
%
%   p = projectPaths();
%
%   Pourquoi cette fonction ?
%   Avant, les scripts utilisaient '..' (dossier parent du dossier COURANT).
%   Cela ne marche que si MATLAB est ouvert dans le dossier MATLAB/.
%   Ici, on part de l'emplacement de CE fichier : les chemins sont donc
%   toujours justes, quel que soit le dossier courant de MATLAB.

    p.matlab  = fileparts(mfilename('fullpath'));   % .../MATLAB
    p.root    = fileparts(p.matlab);                % racine du projet
    p.data    = fullfile(p.root, 'Dataset');
    p.figures = fullfile(p.root, 'Results', 'Figures');
    p.metrics = fullfile(p.root, 'Results', 'Metrics');

    % Fichier .mat créé par step01 et relu par les étapes suivantes
    p.matFile = fullfile(p.data, 'battery_data.mat');
end
