scriptDir = fileparts(mfilename('fullpath'));
root = fileparts(fileparts(scriptDir));
addpath(fullfile(root, 'matlab', 'utils'));
addpath(fullfile(root, 'matlab', 'experiments', '01_section3_2_monotone_1d'));
addpath(fullfile(root, 'matlab', 'experiments', '03_section3_4_2d_surface'));
addpath(fullfile(root, 'matlab', 'experiments', '04_section4_real_data'));

run_section3_2_matlab_methods(1, {'sine'}, {'IP'});
controls = struct();
controls.GP = struct('maxIter', 5);
controls.IP = struct('optimize', 'off', 'maxIter', 5, 'nv', 2);
controls.CGP = struct('maxIter', 2, 'grid1', 2, 'grid2', 4, 'M', 30, 'burnin', 15);
run_section3_4_matlab_methods(1, {'GP', 'IP', 'CGP'}, controls);
run_section4_real_data_matlab(2, {'IP'});

fprintf('MATLAB smoke run passed.\n');
