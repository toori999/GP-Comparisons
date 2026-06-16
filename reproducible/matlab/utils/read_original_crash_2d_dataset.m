function data = read_original_crash_2d_dataset()
%READ_ORIGINAL_CRASH_2D_DATASET Replay the original 2D MATLAB design.
%
% The original GP/IP/CGP scripts generate the crash/mixing data in memory
% after rng(42). Loading the CSV side products loses a little precision, and
% the near-noiseless GP fit is sensitive enough for that rounding to change
% extrapolation. Replaying the generator keeps both data and RNG state aligned
% with the original scripts.
data = draw_crash_2d_dataset(1, 30, 4, 0, 42);
end
