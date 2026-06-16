# Data Sources

## Simulation Data (Sections 3.2, 3.3, 3.4)

All simulation datasets are generated on the fly by the experiment runners
using fixed random seeds. No pre-generated one-dimensional simulation CSV files
are committed to the repository. The seeds and data-generation logic are in:

- `R/utils/data_generators.R`: R-side data generation
- `matlab/utils/`: MATLAB-side data generation

The two-dimensional surface experiment also includes fixed CSV side products in
`data/2d/` for exact reruns of the original train/test split.

## Real Data: Used-Car Prices (Section 4)

**File:** `data/real/cars-mbart.csv`

**Description:** A sample of used-car listings with asking price and mileage.
Log-price is modeled as a monotone decreasing function of mileage.

**Original source:** This dataset was assembled from publicly available used-car
listing data. The CSV contains two columns: `price` (asking price in USD) and
`mileage` (odometer reading in miles).

**Preprocessing:** The monotonicity constraint is applied in the direction
`u = 1 - x`, where `x = (mileage - min) / (max - min)`, so that log-price is
non-decreasing in `u`.

The dataset is stored directly in the repository because it is small and is
required for the Section 4 real-data experiment.
