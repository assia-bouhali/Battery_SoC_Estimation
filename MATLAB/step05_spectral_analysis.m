%% STEP 05 - Ré-échantillonnage et analyse spectrale (FFT, spectrogramme)
% Ce qu'on fait ici :
%   1. Rendre le pas de temps CONSTANT (1 mesure par seconde).
%   2. Calculer la FFT du courant et de la tension pour chaque profil.
%   3. Tracer le spectrogramme de tout l'essai.

clc; clear; close all;

%% 1. Chargement des données (créées par step01)
p = projectPaths();
load(p.matFile, 'dyn');

%% 2. Ré-échantillonnage à 1 Hz
% Problème vu à step03 : le temps entre deux mesures varie (0,001 s à 300 s).
% La FFT a besoin d'un pas constant.
% Solution : une nouvelle grille de temps avec une valeur par seconde,
% et interp1 calcule le courant et la tension sur cette grille.

Fs = 1;                               % fréquence d'échantillonnage (Hz)
t  = (dyn.time(1) : 1 : dyn.time(end))';   % 0 s, 1 s, 2 s, ...

I = interp1(dyn.time, dyn.current, t);   % courant sur la nouvelle grille
V = interp1(dyn.time, dyn.voltage, t);   % tension sur la nouvelle grille

disp(['Avant : ' num2str(numel(dyn.time)) ' mesures irrégulières']);
disp(['Après : ' num2str(numel(t)) ' mesures, une par seconde']);

% Vérification : les mesures d'origine (ronds rouges) doivent tomber
% sur la nouvelle courbe (bleue). Zoom sur 5 minutes.
% On garde la figure dans une variable (fig1) pour pouvoir la sauvegarder.
% On ne garde que les points entre 5400 s et 5700 s (pendant le DST) :
% dessiner les 60 000 points pour n'en montrer que 300 serait très lent.
zoomNew = (t >= 5400) & (t <= 5700);
zoomOld = (dyn.time >= 5400) & (dyn.time <= 5700);

fig1 = figure;
plot(t(zoomNew), I(zoomNew), 'b-');
hold on;
plot(dyn.time(zoomOld), dyn.current(zoomOld), 'ro');
hold off;
xlabel('Temps (s)');
ylabel('Courant (A)');
legend('Après (1 Hz)', 'Avant (mesures d''origine)');
title('Vérification du ré-échantillonnage');
grid on;
drawnow;                              % finir d'afficher la figure avant de la sauvegarder
exportgraphics(fig1, fullfile(p.figures, 'step05_resampling_check.png'));

%% 3. Les 3 profils de conduite
% Début et fin de chaque profil, lus sur la figure de step02 (en heures).
profileNames = {'DST', 'US06', 'FUDS'};
profileStart = [1.33, 4.68, 7.91];    % h
profileEnd   = [3.43, 6.69, 10.04];   % h

%% 4. FFT de chaque profil
% Pour chaque profil :
%   - on prend le morceau de signal correspondant,
%   - on retire sa moyenne (sinon le pic à 0 Hz écrase tout),
%   - on calcule la FFT et on garde les fréquences de 0 à Fs/2 (Nyquist).

fig2 = figure;

for k = 1:3

    % Indices des échantillons de ce profil
    idx = (t >= profileStart(k)*3600) & (t <= profileEnd(k)*3600);

    % --- Courant ---
    x = I(idx) - mean(I(idx));
    N = numel(x);
    X = fft(x);
    ampI = abs(X(1:N/2)) / N * 2;     % amplitude de chaque fréquence
    f = (0:N/2-1)' * Fs / N;          % fréquences correspondantes (Hz)

    % --- Tension ---
    y = V(idx) - mean(V(idx));
    Y = fft(y);
    ampV = abs(Y(1:N/2)) / N * 2;

    % Tracé : courant à gauche, tension à droite, un profil par ligne
    subplot(3, 2, 2*k - 1);
    plot(f * 1000, ampI);
    title([profileNames{k} ' - Courant']);
    xlabel('Fréquence (mHz)');
    ylabel('Amplitude (A)');
    grid on;

    subplot(3, 2, 2*k);
    plot(f * 1000, ampV);
    title([profileNames{k} ' - Tension']);
    xlabel('Fréquence (mHz)');
    ylabel('Amplitude (V)');
    grid on;

    % Fréquence du plus grand pic du courant
    [~, iMax] = max(ampI);
    fPic = f(iMax);

    % Bande utile : fréquence sous laquelle on trouve 99 % de l'énergie
    % (énergie = amplitude au carré, additionnée de 0 Hz jusqu'à f)
    energie = cumsum(ampI.^2) / sum(ampI.^2);
    f99 = f(find(energie >= 0.99, 1));

    disp(' ');
    disp(['===== ' profileNames{k} ' =====']);
    disp(['Durée                 : ' num2str(N/60, '%.0f') ' min']);
    disp(['Pic du courant        : ' num2str(fPic*1000, '%.2f') ' mHz  (période ' num2str(1/fPic, '%.0f') ' s)']);
    disp(['99 % de l''énergie sous : ' num2str(f99*1000, '%.0f') ' mHz']);
end

sgtitle('FFT des 3 profils de conduite');
drawnow;
exportgraphics(fig2, fullfile(p.figures, 'step05_fft_profiles.png'));

%% 5. Spectrogramme
% Le spectrogramme découpe le signal en morceaux de 10 min (600 s),
% fait une FFT sur chaque morceau, et affiche tout en couleur :
%   axe horizontal = temps, axe vertical = fréquence, couleur = puissance.
% Appelé sans sortie, spectrogram trace la figure tout seul.

fig3 = figure;

subplot(2, 1, 1);
spectrogram(I - mean(I), 600, 300, 600, Fs, 'yaxis');
title('Spectrogramme du courant');

subplot(2, 1, 2);
spectrogram(V - mean(V), 600, 300, 600, Fs, 'yaxis');
title('Spectrogramme de la tension');

drawnow;
exportgraphics(fig3, fullfile(p.figures, 'step05_spectrograms.png'));

%% 6. Sauvegarde pour l'étape suivante (filtrage)
save(p.matFile, 't', 'I', 'V', 'Fs', '-append');
disp(' ');
disp('Signaux à 1 Hz sauvegardés dans battery_data.mat');
