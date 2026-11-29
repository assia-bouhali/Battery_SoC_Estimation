%% STEP 09 - Estimation du SoC par filtre de Kalman
% Idée : combiner les deux méthodes précédentes.
%   - Comptage de Coulomb (step08) : précis à court terme, mais il dérive.
%   - Tension + courbe OCV (step07) : ne dérive pas, mais imprécise.
%
% À chaque seconde, le filtre fait 2 choses :
%   1. PRÉDICTION : il avance le SoC avec le comptage de Coulomb.
%   2. CORRECTION : il compare la tension mesurée à la tension "prévue"
%      pour ce SoC, et corrige un peu le SoC si elles sont différentes.
%
% Modèle de la batterie utilisé pour "prévoir" la tension :
%   V = OCV(SoC) + R0 * I
%   (OCV de step07, R0 = résistance interne, I > 0 en charge)
%
% Test : on donne au filtre les MÊMES défauts qu'à step08
% (départ faux à 30 %, capteur décalé de +10 mA) et on regarde s'il
% retrouve le SoC de référence.

clc; clear; close all;

%% 1. Chargement (step05 : t, I, V ; step07 : courbe OCV, capacité ; step08 : référence)
p = projectPaths();
load(p.matFile, 't', 'I', 'V', 'SoCGrid', 'OCV', 'capacity', 'SoC_ref');

N  = numel(t);
tH = t / 3600;

%% 2. Résistance interne R0
% Quand le courant saute brusquement de dI, la tension saute de dV = R0 * dI.
% On prend tous les grands sauts de courant (> 0,5 A en 1 s) et la médiane de dV/dI.
dI = diff(I);
dV = diff(V);
grandsSauts = abs(dI) > 0.5;
R0 = median(dV(grandsSauts) ./ dI(grandsSauts));
disp(['Résistance interne R0 = ' num2str(R0*1000, '%.0f') ' mOhm  (' ...
      num2str(sum(grandsSauts)) ' sauts de courant utilisés)']);

%% 3. Pente de la courbe OCV : dOCV/dSoC (en V par %)
% Le filtre en a besoin pour savoir de combien corriger le SoC
% quand la tension est fausse de quelques mV.
dOCV = gradient(OCV, SoCGrid);

%% 4. Réglages du filtre
% P  : incertitude sur le SoC (en %^2). Au départ, on ne sait pas grand-chose.
% Qn : incertitude ajoutée à chaque seconde par le comptage de Coulomb.
% Rn : incertitude sur la tension prévue (le modèle V = OCV + R0*I est simple :
%      il ignore l'hystérésis de ~50 mV vue à step07).
% Qn petit / Rn grand -> le filtre croit surtout le comptage de Coulomb.
% Qn grand / Rn petit -> le filtre croit surtout la tension.
% Valeurs choisies après essais : un bon compromis pour les 2 défauts testés.
P0 = 100;      % (10 %)^2
Qn = 1e-5;
Rn = 0.3;

%% 5. Les deux cas testés (mêmes défauts qu'à step08)
caseNames  = {'Départ faux (30 %)', 'Capteur décalé (+10 mA)'};
caseStart  = [30, 0];        % SoC de départ donné au filtre (%)
caseOffset = [0, 0.010];     % décalage du capteur de courant (A)

SoC_cc = zeros(N, 2);        % comptage de Coulomb seul (avec le défaut)
SoC_kf = zeros(N, 2);        % filtre de Kalman (avec le même défaut)

for c = 1:2

    Imes = I + caseOffset(c);          % courant "mesuré" par le capteur

    % --- Comptage de Coulomb seul, pour comparer ---
    SoC_cc(:, c) = caseStart(c) + cumtrapz(t, Imes) / 3600 / capacity * 100;

    % --- Filtre de Kalman ---
    soc = caseStart(c);
    P   = P0;

    for n = 1:N

        % 1) PRÉDICTION : comptage de Coulomb sur une seconde
        if n > 1
            dt  = t(n) - t(n-1);
            soc = soc + Imes(n-1) * dt / 3600 / capacity * 100;
            P   = P + Qn;              % l'incertitude augmente un peu
        end

        % 2) CORRECTION avec la tension
        socLim = min(max(soc, 0), 100);                         % rester dans la courbe
        Vpred  = interp1(SoCGrid, OCV,  socLim) + R0 * Imes(n);  % tension prévue
        H      = interp1(SoCGrid, dOCV, socLim);                 % pente de la courbe OCV

        K   = P * H / (H * P * H + Rn);      % gain de Kalman : combien on corrige
        soc = soc + K * (V(n) - Vpred);      % correction du SoC
        P   = (1 - K * H) * P;               % l'incertitude diminue

        SoC_kf(n, c) = soc;
    end
end

%% 6. Figure : SoC estimé dans les deux cas
fig1 = figure;
for c = 1:2
    subplot(2, 1, c);
    plot(tH, SoC_ref, 'b', 'LineWidth', 1.5);
    hold on;
    plot(tH, SoC_cc(:, c), 'r', 'LineWidth', 1);
    plot(tH, SoC_kf(:, c), 'g', 'LineWidth', 1);
    hold off;
    xlim([0 max(tH)]);
    ylim([-10 130]);
    xlabel('Temps (h)');
    ylabel('SoC (%)');
    title(caseNames{c});
    legend('Référence', 'Coulomb seul', 'Kalman', 'Location', 'northeast');
    grid on;
end
drawnow;
exportgraphics(fig1, fullfile(p.figures, 'step09_kalman_soc.png'));

%% 7. Figure : erreur par rapport à la référence
fig2 = figure;
for c = 1:2
    subplot(2, 1, c);
    plot(tH, SoC_cc(:, c) - SoC_ref, 'r', 'LineWidth', 1);
    hold on;
    plot(tH, SoC_kf(:, c) - SoC_ref, 'g', 'LineWidth', 1);
    hold off;
    yline(0, 'k--');
    xlim([0 max(tH)]);
    xlabel('Temps (h)');
    ylabel('Erreur (%)');
    title(['Erreur - ' caseNames{c}]);
    legend('Coulomb seul', 'Kalman', 'Location', 'best');
    grid on;
end
drawnow;
exportgraphics(fig2, fullfile(p.figures, 'step09_kalman_error.png'));

%% 8. Résultats chiffrés
% RMSE = racine de la moyenne des erreurs au carré (erreur "moyenne").
% On ignore la première heure : le temps que le filtre se corrige.
apres1h = tH > 1;

disp(' ');
disp('===== RÉSULTATS (après la 1re heure) =====');
for c = 1:2
    err_cc = SoC_cc(apres1h, c) - SoC_ref(apres1h);
    err_kf = SoC_kf(apres1h, c) - SoC_ref(apres1h);
    disp(['--- ' caseNames{c} ' ---']);
    disp(['Coulomb seul : RMSE = ' num2str(sqrt(mean(err_cc.^2)), '%.1f') ...
          ' %,  erreur max = ' num2str(max(abs(err_cc)), '%.1f') ...
          ' %,  erreur finale = ' num2str(err_cc(end), '%.1f') ' %']);
    disp(['Kalman       : RMSE = ' num2str(sqrt(mean(err_kf.^2)), '%.1f') ...
          ' %,  erreur max = ' num2str(max(abs(err_kf)), '%.1f') ...
          ' %,  erreur finale = ' num2str(err_kf(end), '%.1f') ' %']);
end

%% 9. Sauvegarde
save(p.matFile, 'SoC_kf', 'R0', 'Qn', 'Rn', 'P0', '-append');
disp(' ');
disp('Résultats du filtre de Kalman sauvegardés dans battery_data.mat');
