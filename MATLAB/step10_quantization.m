%% STEP 10 - Effet de la quantification
% Sur un vrai système (microcontrôleur, FPGA), les nombres ont un nombre
% de bits LIMITÉ. Quantifier = remplacer une valeur par le niveau le plus
% proche parmi 2^B niveaux.  Pas de quantification : q = plage / 2^B.
%
% Deux questions :
%   A. Le convertisseur (CAN) qui mesure V et I a B bits :
%      quelle erreur sur les mesures et sur le SoC ?
%   B. Les coefficients des filtres de step06 sont stockés sur B bits :
%      les filtres marchent-ils encore ?

clc; clear; close all;

%% 1. Chargement
p = projectPaths();
load(p.matFile, 't', 'I', 'V', 'capacity', 'SoC_ref', 'b_fir', 'b_iir', 'a_iir');
tH = t / 3600;

%% ===================== PARTIE A : QUANTIFICATION DES MESURES =====================
% Plages de mesure choisies (comme un vrai CAN) :
%   tension : 0 à 5 V       -> plage de 5 V
%   courant : -5 A à +5 A   -> plage de 10 A
plageV = 5;
plageI = 10;
nbBits = [8 10 12 16];

disp('===== A. QUANTIFICATION DES MESURES (CAN) =====');
disp('Bits |  q tension | erreur RMS (théorie q/√12) |  q courant | SoC: arrondi | SoC: troncature');

erreurTronc = zeros(numel(t), numel(nbBits));   % pour la figure

for k = 1:numel(nbBits)
    B  = nbBits(k);
    qV = plageV / 2^B;          % pas de quantification de la tension (V)
    qI = plageI / 2^B;          % pas de quantification du courant (A)

    % Quantification par ARRONDI au niveau le plus proche
    Vq = round(V / qV) * qV;
    Iq = round(I / qI) * qI;

    % Quantification par TRONCATURE (on garde le niveau du dessous)
    It = floor(I / qI) * qI;

    % Erreur de quantification sur la tension, comparée à la théorie q/√12
    erreurV = Vq - V;
    rmsV    = sqrt(mean(erreurV.^2));
    rmsTheo = qV / sqrt(12);

    % Effet sur le SoC (comptage de Coulomb avec le courant quantifié)
    SoC_arrondi = cumtrapz(t, Iq) / 3600 / capacity * 100;
    SoC_tronque = cumtrapz(t, It) / 3600 / capacity * 100;
    errArrondi  = max(abs(SoC_arrondi - SoC_ref));
    errTronque  = SoC_tronque(end) - SoC_ref(end);
    erreurTronc(:, k) = SoC_tronque - SoC_ref;

    disp([sprintf('%4d', B) ' | ' sprintf('%7.3f mV', qV*1000) ' | ' ...
          sprintf('%7.3f mV (%7.3f mV)', rmsV*1000, rmsTheo*1000) '      | ' ...
          sprintf('%7.2f mA', qI*1000) ' | ' sprintf('max %5.2f %%', errArrondi) '   | ' ...
          sprintf('fin %6.2f %%', errTronque)]);
end

% Figure A : (1) la tension quantifiée en "escalier", (2) dérive due à la troncature
B  = 8;
qV = plageV / 2^B;
Vq8 = round(V / qV) * qV;
fenetre = (t >= 5400) & (t <= 5520);   % 2 minutes pendant le DST

figA = figure;
subplot(2, 1, 1);
plot(t(fenetre), V(fenetre), 'b', 'LineWidth', 1.2);
hold on;
stairs(t(fenetre), Vq8(fenetre), 'r', 'LineWidth', 1);
hold off;
xlabel('Temps (s)');
ylabel('Tension (V)');
legend('Tension réelle', 'Quantifiée sur 8 bits', 'Location', 'best');
title('Quantification de la tension (8 bits, q = 19,5 mV)');
grid on;

subplot(2, 1, 2);
plot(tH, erreurTronc, 'LineWidth', 1.2);
yline(0, 'k--');
xlim([0 max(tH)]);
xlabel('Temps (h)');
ylabel('Erreur de SoC (%)');
legend('8 bits', '10 bits', '12 bits', '16 bits', 'Location', 'southwest');
title('Courant quantifié par TRONCATURE : l''erreur de SoC s''accumule');
grid on;

drawnow;
exportgraphics(figA, fullfile(p.figures, 'step10_adc_quantization.png'));

%% ===================== PARTIE B : QUANTIFICATION DES COEFFICIENTS =====================
% Sur FPGA, un coefficient c est stocké comme un entier : round(c * 2^B).
% La valeur réellement utilisée est donc round(c * 2^B) / 2^B.
nbBitsCoef = [8 12 16 24];

disp(' ');
disp('===== B. QUANTIFICATION DES COEFFICIENTS DES FILTRES =====');

% --- IIR : la stabilité dépend des pôles (racines de a) ---
% Le filtre est stable si TOUS les pôles sont à l'intérieur du cercle unité
% (module < 1). Les pôles de notre IIR sont à 0,998 : très près de 1 !
disp(['IIR original : plus grand module de pôle = ' num2str(max(abs(roots(a_iir))), '%.6f')]);
for k = 1:numel(nbBitsCoef)
    B  = nbBitsCoef(k);
    aq = round(a_iir * 2^B) / 2^B;
    poleMax = max(abs(roots(aq)));
    if poleMax < 1
        etat = 'STABLE';
    else
        etat = 'INSTABLE';
    end
    disp(['IIR ' sprintf('%2d', B) ' bits : plus grand module de pôle = ' ...
          num2str(poleMax, '%.6f') '  ->  ' etat]);
end

% --- FIR : toujours stable (pas de pôles), on regarde sa réponse ---
[H0, f] = freqz(b_fir, 1, 8192, 1);
figB = figure;
plot(f*1000, 20*log10(abs(H0)), 'k', 'LineWidth', 1.5);
hold on;
% Pour juger le filtre, on regarde le PIRE gain dans la bande coupée
% (au-delà de 2 mHz) : c'est le plus haut lobe secondaire.
bandeCoupee = f > 0.002;
disp(' ');
disp(['FIR original : pire gain au-delà de 2 mHz = ' ...
      num2str(max(20*log10(abs(H0(bandeCoupee)))), '%.0f') ' dB']);
for k = 1:numel(nbBitsCoef)
    B  = nbBitsCoef(k);
    bq = round(b_fir * 2^B) / 2^B;
    Hq = freqz(bq, 1, 8192, 1);
    plot(f*1000, 20*log10(abs(Hq) + 1e-12), 'LineWidth', 1);
    disp(['FIR ' sprintf('%2d', B) ' bits : pire gain au-delà de 2 mHz = ' ...
          num2str(max(20*log10(abs(Hq(bandeCoupee)) + 1e-12)), '%.0f') ' dB']);
end
hold off;
xlim([0 10]);
ylim([-120 5]);
xlabel('Fréquence (mHz)');
ylabel('Gain (dB)');
legend('Original', '8 bits', '12 bits', '16 bits', '24 bits', 'Location', 'northeast');
title('FIR : effet de la quantification des coefficients');
grid on;
drawnow;
exportgraphics(figB, fullfile(p.figures, 'step10_fir_coefficients.png'));
