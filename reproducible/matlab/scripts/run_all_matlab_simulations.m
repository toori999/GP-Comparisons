scriptDir = fileparts(mfilename('fullpath'));
root = fileparts(fileparts(scriptDir));
addpath(fullfile(root, 'matlab', 'utils'));
addpath(fullfile(root, 'matlab', 'experiments', '01_section3_2_monotone_1d'));
addpath(fullfile(root, 'matlab', 'experiments', '02_section3_3_convex_1d'));
addpath(fullfile(root, 'matlab', 'experiments', '03_section3_4_2d_surface'));

run_section3_2_matlab_methods();
run_section3_3_matlab_methods();
run_section3_4_matlab_methods();
