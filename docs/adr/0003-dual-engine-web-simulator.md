# Dual-Engine Web Simulator for Dial Calibration

Developing watch face layouts solely inside the native Connect IQ simulator is slow and lacks direct visual comparison tooling against physical watch photos. We created a parallel HTML5 Canvas web studio running on a zero-dependency local Node.js server that replicates Monkey C vector coordinates, subdial angles, and font metrics. This enables millimeter-level alignment tuning, pixel-matching overlay tests against wrist reference photos, and instant theme inspection before building Connect IQ binaries.
