# Synthetic Aperture & Plane Wave Ultrasound Dataset Generator

A MATLAB-based simulation pipeline for generating ultrasound B-mode image datasets using **Synthetic Aperture (SA)**, **single-angle Plane Wave (PW)**, and **multi-angle compounded Plane Wave** imaging modes. Built on the [MUST (MATLAB UltraSound Toolbox)](https://www.biomecardio.com/MUST/).

---

## Overview

This tool simulates ultrasound acquisitions from grayscale phantom images and produces beamformed, log-compressed B-mode images for each imaging mode. The results are saved in HDF5 (`.h5`) format, making the outputs easy to load in MATLAB, Python, or any HDF5-compatible environment.

### Imaging Modes

| Mode | Description |
|---|---|
| **Single PW** | Single plane wave transmission at 0° steering angle |
| **Multi-angle PW** | Coherent compounding of steered plane waves across a range of angles (default: −18° to +18°) |
| **Synthetic Aperture** | Single-element transmit / full-aperture receive, coherently compounded across selected elements |

### Simulation Pipeline

```
Phantom Image (.png)
    │
    ├─► Scatterer generation (genscat)
    │
    ├─► Single PW (0°)  ──► simus ──► rf2iq ──► das ──► bmode ──► B_PW_single
    │
    ├─► Multi-angle PW   ──► [loop over angles] ──► coherent sum ──► bmode ──► B_PW_multi
    │
    └─► Synthetic Aperture ──► [loop over elements] ──► coherent sum ──► bmode ──► B_SA_compound
          │
          └─► All saved to .h5 file
```

---

## Requirements

- **MATLAB** R2020a or later (with Parallel Computing Toolbox recommended)
- **MUST Toolbox** — Download and install from:  
  [https://www.biomecardio.com/MUST/](https://www.biomecardio.com/MUST/)  
  Ensure the MUST toolbox is on your MATLAB path (`addpath`).

---

## Project Structure

```
.
├── main_SA_PW_Generation.m        % Entry point — batch-processes all images
├── SA_PW_DatasetGeneration.m      % Core simulation function
├── ReferenceImages/               % Input phantom images (.png)
│   ├── phantom_0001.png
│   ├── phantom_0002.png
│   └── ...
└── Results_compounded/            % Output folder (auto-created)
    ├── phantom_0001.h5
    ├── phantom_0002.h5
    └── ...
```

---

## Usage

### Quick Start

1. Place your grayscale phantom images (`.png`) in the `ReferenceImages/` folder.
2. Open `main_SA_PW_Generation.m` and set the desired parameters:

```matlab
n_PW = 75;   % Number of plane wave angles (steered from -18° to +18°)
n_SA = 128;  % Number of SA transmit elements (uniformly spaced across the aperture)
```

3. Run:

```matlab
>> main_SA_PW_Generation
```

### Single Image

To process a single image directly:

```matlab
SA_PW_DatasetGeneration('ReferenceImages/phantom_0001.png', 75, 128);
```

#### Function Signature

```matlab
SA_PW_DatasetGeneration(inputPath, n_PW, n_SA)
```

| Parameter | Type | Description |
|---|---|---|
| `inputPath` | `string` | Path to the input phantom image (`.png`) |
| `n_PW` | `int` | Number of steered plane wave angles (linearly spaced from −18° to +18°) |
| `n_SA` | `int` | Number of SA transmit elements (linearly spaced across the 128-element aperture) |

---

## Output Format

Results are saved as HDF5 files in the `Results_compounded/` directory. Each `.h5` file contains:

| Dataset | Shape | Description |
|---|---|---|
| `/B_PW_single` | `[N_cols × N_rows]` | B-mode image from single PW (0°) |
| `/B_PW_multi` | `[N_cols × N_rows]` | Coherent compounded multi-angle PW B-mode |
| `/B_SA_compound` | `[N_cols × N_rows]` | Coherent compounded SA B-mode |
| `/xi_cm` | `[1 × N_rows]` | Lateral axis in cm |
| `/zi_cm` | `[1 × N_cols]` | Axial (depth) axis in cm |

### Reading Results

**MATLAB:**
```matlab
B_PW  = h5read('Results_compounded/phantom_0001.h5', '/B_PW_single');
B_MA  = h5read('Results_compounded/phantom_0001.h5', '/B_PW_multi');
B_SA  = h5read('Results_compounded/phantom_0001.h5', '/B_SA_compound');
xi    = h5read('Results_compounded/phantom_0001.h5', '/xi_cm');
zi    = h5read('Results_compounded/phantom_0001.h5', '/zi_cm');

figure; imagesc(xi, zi, B_MA); colormap gray; axis image;
xlabel('[cm]'); ylabel('[cm]'); title('Multi-angle PW Compound');
```

**Python:**
```python
import h5py
import matplotlib.pyplot as plt

with h5py.File('Results_compounded/phantom_0001.h5', 'r') as f:
    B_MA = f['/B_PW_multi'][:]
    xi   = f['/xi_cm'][:]
    zi   = f['/zi_cm'][:]

plt.imshow(B_MA, cmap='gray', extent=[xi.min(), xi.max(), zi.max(), zi.min()])
plt.xlabel('Lateral [cm]'); plt.ylabel('Depth [cm]')
plt.title('Multi-angle PW Compound')
plt.show()
```

---

## Simulation Parameters

The following default transducer and simulation parameters are used (via MUST's `getparam('L11-5V')`):

| Parameter | Value | Description |
|---|---|---|
| Transducer | L11-5V | 128-element linear array |
| Center frequency | ~7.6 MHz | From L11-5V specs |
| Sampling frequency | 4 × f_c | Defined in code |
| Speed of sound | 1540 m/s | Soft tissue assumption |
| Scan depth | 5 cm | `depthofScan` |
| Scan width | 4 cm | `widthOfScan` |
| Image grid | 2000 × 2000 | `N_rows × N_cols` |
| PW angle range | −18° to +18° | `linspace(-18, 18, n_PW)` |
| Dynamic range | 60 dB | Log-compression in `bmode()` |

---

## References

If you use this code, please cite the following:

### MUST Toolbox

1. **D. Garcia**, "SIMUS: An open-source simulator for medical ultrasound imaging. Part I: Theory & examples," *Computer Methods and Programs in Biomedicine*, vol. 218, 106726, 2022.  
   DOI: [10.1016/j.cmpb.2022.106726](https://doi.org/10.1016/j.cmpb.2022.106726)

2. **D. Garcia**, "Make the most of MUST, an open-source Matlab UltraSound Toolbox," *IEEE International Ultrasonics Symposium (IUS)*, 2021.  
   DOI: [10.1109/IUS52206.2021.9593605](https://doi.org/10.1109/IUS52206.2021.9593605)

### Delay-and-Sum Beamforming

3. **V. Perrot, M. Polichetti, F. Varray, and D. Garcia**, "So you think you can DAS? A viewpoint on delay-and-sum beamforming," *Ultrasonics*, vol. 111, 106309, 2021.  
   DOI: [10.1016/j.ultras.2020.106309](https://doi.org/10.1016/j.ultras.2020.106309)

---

## Author

**Mahesh Raveendranatha Panicker**  
📧 [drsigpro@gmail.com](mailto:drsigpro@gmail.com)

---

## License

This project is provided for research and educational purposes. Please see the [MUST Toolbox license](https://www.biomecardio.com/MUST/) for terms regarding the underlying simulation engine.
