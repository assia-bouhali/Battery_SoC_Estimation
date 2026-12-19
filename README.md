# Estimation de l'état de charge (SoC) d'une batterie

Estimation de l'état de charge (SoC) d'une batterie LiFePO4 à partir des signaux de tension et de courant,
par traitement du signal (FFT, filtrage FIR/IIR, quantification) et filtre de Kalman.

## Données

- Source : CALCE Battery Research Group, University of Maryland
  (cellules LiFePO4 A123) : https://calce.umd.edu/battery-data
- Cellules : `A1-007` (développement) et `A1-008` (validation)
- Essais à 25 °C :
  - `OCV_25C` : essai à faible courant, sert à relier la tension au repos au SoC
  - `Dynamic_25C` : profils de conduite DST, US06 et FUDS

Les fichiers Excel ne sont pas sur GitHub (trop lourds). Pour reproduire :
télécharger les fichiers et les placer ainsi :

```
Dataset/
├── OCV_25C/      A1-007-OCV-25-20120905.xlsx, A1-008-OCV-25-20120905.xlsx
└── Dynamic_25C/  A1-007-DST-US06-FUDS-25-20120827.xlsx, A1-008-DST-US06-FUDS-25-20120827.xlsx
```

## Organisation

```
MATLAB/     scripts, à lancer dans l'ordre
Simulink/   modèles Simulink (filtrage FIR/IIR, comptage de Coulomb)
FPGA/       code VHDL (à venir)
Results/    figures et tableaux générés par les scripts
```

## Étapes

| Script | Rôle | État |
|---|---|---|
| `step01_data_import.m` | Lit les Excel une fois, sauvegarde `Dataset/battery_data.mat` | fait |
| `step02_data_visualization.m` | Tension, courant, température en fonction du temps | fait |
| `step03_data_preprocessing.m` | Contrôle qualité, période d'échantillonnage | fait |
| `step04_ocv_analysis.m` | Périodes de repos et stabilité de la tension (essai OCV) | fait |
| `step05_spectral_analysis.m` | Ré-échantillonnage à 1 Hz, FFT des profils, résolution Δf, fenêtres rectangulaire/Hamming, spectrogramme | fait |
| `step06_filtering.m` | Filtre passe-bas FIR et IIR (fc = 1 mHz) sur la tension | fait |
| `step07_ocv_soc_curve.m` | Courbe OCV = f(SoC) et capacité, à partir de l'essai à 0,05 A | fait |
| `step08_coulomb_counting.m` | SoC par comptage de Coulomb, vérification, défauts (départ faux, offset) | fait |
| `step09_kalman_filter.m` | SoC par filtre de Kalman (modèle OCV + R0), testé contre les défauts de step08 | fait |
| `step10_quantization.m` | Quantification : mesures sur B bits (arrondi / troncature) et coefficients des filtres | fait |
| `step11_simulink_prep.m` + `step11_simulink_compare.m` | Modèles Simulink `step11_filtrage.slx` et `step11_coulomb.slx`, comparés aux résultats MATLAB | fait |

## Résultats

### 1. Les signaux mesurés

Tension, courant et température pendant l'essai dynamique (profils DST, US06 puis FUDS).
Le courant change sans arrêt : c'est la situation réelle où il faut estimer le SoC.

![Signaux de l'essai dynamique](Results/Figures/step02_dynamic_signals.png)

### 2. Filtrage passe-bas de la tension (FIR et IIR)

Un filtre passe-bas (fc = 1 mHz) garde la tendance lente de la tension et enlève les impulsions rapides.

| Filtre | Coefficients | Retard | Atténuation du cycle DST |
|---|---|---|---|
| FIR (ordre 1800) | 1801 | 900 s | −77 dB |
| IIR Butterworth (ordre 4) | 10 | 418 s | −35 dB |

![Tension avant et après filtrage](Results/Figures/step06_filtered_voltage.png)

### 3. Courbe OCV = f(SoC)

Construite à partir d'une décharge et d'une charge très lentes (0,05 A).
Capacité mesurée : **1,06 Ah**. Sur le plateau, la tension ne varie que de **1,6 mV par % de SoC** :
lire le SoC directement depuis la tension n'est donc pas fiable.

![Courbe OCV-SoC et hystérésis](Results/Figures/step07_ocv_soc_curve.png)

### 4. Filtre de Kalman contre comptage de Coulomb

Le comptage de Coulomb ne corrige jamais une erreur de départ et dérive si le capteur de courant est décalé.
Le filtre de Kalman corrige l'estimation grâce à la tension mesurée (modèle V = OCV(SoC) + R0·I, R0 ≈ 157 mΩ).

| Cas testé | Coulomb seul (RMSE) | Kalman (RMSE) |
|---|---|---|
| Départ faux (30 %) | 30,0 % | **1,3 %** |
| Capteur décalé (+10 mA) | 5,8 % | **3,2 %** |

![SoC estimé par Kalman et par Coulomb](Results/Figures/step09_kalman_soc.png)

![Erreur d'estimation](Results/Figures/step09_kalman_error.png)

### 5. Effet de la quantification

Quand les coefficients des filtres sont codés sur un nombre limité de bits, l'IIR devient instable
(pôles hors du cercle unité), alors que le FIR reste stable : à partir de 16 bits, il garde presque
la même atténuation que le filtre d'origine.

![FIR : effet de la quantification des coefficients](Results/Figures/step10_fir_coefficients.png)

### 6. Simulink

Le filtrage et le comptage de Coulomb ont été refaits sous forme de schémas-blocs Simulink.

![Modèle Simulink de filtrage](Results/Figures/step11_model_filtrage.png)

![Modèle Simulink du comptage de Coulomb](Results/Figures/step11_model_coulomb.png)

Les sorties Simulink et MATLAB se superposent exactement
(écart maximal : 5·10⁻¹⁵ V pour le FIR, 6·10⁻⁸ V pour l'IIR, 6·10⁻¹² % pour le SoC).

![Comparaison Simulink et MATLAB](Results/Figures/step11_simulink_vs_matlab.png)

Toutes les figures sont dans [`Results/Figures`](Results/Figures).

## Utilisation

Ouvrir MATLAB (R2026a), aller dans le dossier `MATLAB/`, puis lancer d'abord :

```matlab
step01_data_import
```

Ensuite, chaque script peut être lancé seul.
