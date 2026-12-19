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

## Utilisation

Ouvrir MATLAB (R2026a), aller dans le dossier `MATLAB/`, puis lancer d'abord :

```matlab
step01_data_import
```

Ensuite, chaque script peut être lancé seul.
