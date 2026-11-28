%% STEP 06 - Filtrage numérique de la tension (FIR et IIR)
% Idée :
%   La tension contient deux choses mélangées :
%     - une variation LENTE (des heures) : c'est l'état de charge qui baisse ;
%     - des variations RAPIDES (secondes, minutes) : la réponse aux impulsions
%       de courant (résistance interne).
%   Un filtre PASSE-BAS garde la partie lente et enlève la partie rapide.
%
% Choix de la fréquence de coupure fc = 1 mHz (période 1000 s ≈ 17 min) :
%   - le SoC change sur environ 2 h  -> 0,14 mHz : doit PASSER (< fc) ;
%   - le cycle DST dure 360 s        -> 2,77 mHz : doit être COUPÉ (> fc).
%
% On compare deux types de filtres :
%   - FIR : coefficients b seulement, phase linéaire, mais beaucoup de coefficients ;
%   - IIR (Butterworth) : coefficients b et a, très peu de coefficients,
%     mais la phase n'est pas linéaire.
%
% Remarque : on ne filtre PAS le courant. step05 a montré que ses variations
% rapides sont du vrai signal : les enlever fausserait le comptage de Coulomb.

clc; clear; close all;

%% 1. Chargement des signaux à 1 Hz (créés par step05)
p = projectPaths();
load(p.matFile, 't', 'V', 'Fs');

fc = 0.001;                 % fréquence de coupure (Hz) = 1 mHz
Wn = fc / (Fs/2);           % fréquence normalisée (1 = Nyquist), demandée par MATLAB

%% 2. Conception du filtre FIR
% fir1(N, Wn) : filtre passe-bas d'ordre N (N+1 coefficients), fenêtre de Hamming.
% N = 1800 : il faut un ordre élevé car fc est très basse.
% Retard d'un FIR = N/2 échantillons = 900 s (15 min).
N_fir = 1800;
b_fir = fir1(N_fir, Wn);
a_fir = 1;                  % un FIR n'a pas de dénominateur

%% 3. Conception du filtre IIR (Butterworth)
% butter(n, Wn) : filtre passe-bas de Butterworth d'ordre n.
% Ordre 4 -> seulement 5 coefficients b et 5 coefficients a.
n_iir = 4;
[b_iir, a_iir] = butter(n_iir, Wn);

%% 4. Réponses en fréquence des deux filtres
% freqz calcule le gain du filtre pour chaque fréquence.
[H_fir, f] = freqz(b_fir, a_fir, 8192, Fs);
[H_iir, ~] = freqz(b_iir, a_iir, 8192, Fs);

fig1 = figure;
plot(f*1000, 20*log10(abs(H_fir)), 'b', 'LineWidth', 1.2);
hold on;
plot(f*1000, 20*log10(abs(H_iir)), 'r', 'LineWidth', 1.2);
xline(1, 'k--', 'fc = 1 mHz');
xline(2.77, 'k:', 'cycle DST');
hold off;
xlim([0 10]);
ylim([-120 5]);
xlabel('Fréquence (mHz)');
ylabel('Gain (dB)');
legend('FIR ordre 1800', 'IIR Butterworth ordre 4', 'Location', 'southwest');
title('Réponse en fréquence des filtres');
grid on;
drawnow;
exportgraphics(fig1, fullfile(p.figures, 'step06_frequency_response.png'));

%% 5. Application des filtres
% filter(b, a, x) : applique le filtre en temps réel (comme sur un FPGA),
%                   donc avec un retard.
% filtfilt(b, a, x) : filtre une fois en avant, une fois en arrière
%                   -> retard nul, mais impossible en temps réel (hors ligne).
%
% filter part de 0 : on retire la première valeur avant de filtrer et on la
% rajoute après, pour éviter un faux départ de 0 V à 2,77 V.
V0 = V(1);
V_fir  = filter(b_fir, a_fir, V - V0) + V0;
V_iir  = filter(b_iir, a_iir, V - V0) + V0;
V_zero = filtfilt(b_iir, a_iir, V);

%% 6. Figure avant / après filtrage
tH = t / 3600;              % temps en heures

fig2 = figure;

subplot(2, 1, 1);           % tout l'essai
plot(tH, V, 'Color', [0.7 0.7 0.7]);
hold on;
plot(tH, V_fir, 'b', 'LineWidth', 1.2);
plot(tH, V_iir, 'r', 'LineWidth', 1.2);
plot(tH, V_zero, 'g', 'LineWidth', 1.2);
hold off;
xlim([0 max(tH)]);          % l'axe s'arrête à la fin des données
xlabel('Temps (h)');
ylabel('Tension (V)');
legend('Avant (brut)', 'FIR (filter)', 'IIR (filter)', 'IIR (filtfilt)', 'Location', 'southwest');
title('Tension avant et après filtrage - tout l''essai');
grid on;

subplot(2, 1, 2);           % zoom sur le profil DST
plot(tH, V, 'Color', [0.7 0.7 0.7]);
hold on;
plot(tH, V_fir, 'b', 'LineWidth', 1.2);
plot(tH, V_iir, 'r', 'LineWidth', 1.2);
plot(tH, V_zero, 'g', 'LineWidth', 1.2);
hold off;
xlim([1.3 3.5]);
xlabel('Temps (h)');
ylabel('Tension (V)');
title('Zoom sur le profil DST');
grid on;

drawnow;
exportgraphics(fig2, fullfile(p.figures, 'step06_filtered_voltage.png'));

%% 7. Comparaison chiffrée des deux filtres
% Atténuation à la fréquence du cycle DST (2,77 mHz)
[~, iDST] = min(abs(f - 0.00277));
att_fir = 20*log10(abs(H_fir(iDST)));
att_iir = 20*log10(abs(H_iir(iDST)));

% Retard pour les variations lentes (mesuré à 0,1 mHz)
retard_fir = N_fir / 2;
gd = grpdelay(b_iir, a_iir, [0.0001 0.0002], Fs);
retard_iir = gd(1);

disp('===== COMPARAISON FIR / IIR =====');
disp(['FIR : ' num2str(numel(b_fir)) ' coefficients, retard ' num2str(retard_fir, '%.0f') ...
      ' s, atténuation du cycle DST ' num2str(att_fir, '%.0f') ' dB']);
disp(['IIR : ' num2str(numel(b_iir) + numel(a_iir)) ' coefficients, retard ' num2str(retard_iir, '%.0f') ...
      ' s, atténuation du cycle DST ' num2str(att_iir, '%.0f') ' dB']);
disp('IIR avec filtfilt : retard 0 s (mais seulement hors ligne)');

%% 8. Sauvegarde pour la suite
V_filtered = V_zero;
save(p.matFile, 'V_filtered', 'fc', 'b_fir', 'b_iir', 'a_iir', '-append');
disp(' ');
disp('Tension filtrée sauvegardée dans battery_data.mat');
