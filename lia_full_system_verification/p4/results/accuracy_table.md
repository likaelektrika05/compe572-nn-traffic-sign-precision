## Match with MATLAB, every possible color (16,777,216)

| Bits | Match |
|---|---|
| 16 | 99.81% |
| 8 | 99.55% |
| 4 | 93.73% |

## Test photo at each saturation

- **Same photo**: matches MATLAB run on that same photo (hardware rounding error)
- **vs original**: matches MATLAB on the normal photo (does it still find the sign?)

| Saturation | Version | Same photo | vs original | White pixels |
|---|---|---|---|---|
| 0.0 | MATLAB | 100.00% | 82.20% | 0.0% |
| 0.0 | 16-bit | 100.00% | 82.20% | 0.0% |
| 0.0 | 8-bit | 100.00% | 82.20% | 0.0% |
| 0.0 | 4-bit | 100.00% | 82.20% | 0.0% |
| 0.5 | MATLAB | 100.00% | 96.82% | 14.6% |
| 0.5 | 16-bit | 99.86% | 96.97% | 14.8% |
| 0.5 | 8-bit | 99.69% | 96.60% | 14.4% |
| 0.5 | 4-bit | 90.58% | 89.09% | 20.7% |
| 1.0 | MATLAB | 100.00% | 100.00% | 17.8% |
| 1.0 | 16-bit | 99.95% | 99.95% | 17.8% |
| 1.0 | 8-bit | 99.91% | 99.91% | 17.8% |
| 1.0 | 4-bit | 86.75% | 86.75% | 29.5% |
| 1.5 | MATLAB | 100.00% | 83.42% | 34.4% |
| 1.5 | 16-bit | 99.25% | 82.67% | 35.1% |
| 1.5 | 8-bit | 98.76% | 83.23% | 34.6% |
| 1.5 | 4-bit | 82.17% | 78.07% | 39.5% |
| 2.0 | MATLAB | 100.00% | 71.25% | 46.6% |
| 2.0 | 16-bit | 99.67% | 70.92% | 46.9% |
| 2.0 | 8-bit | 99.20% | 71.50% | 46.3% |
| 2.0 | 4-bit | 93.17% | 70.57% | 47.2% |
