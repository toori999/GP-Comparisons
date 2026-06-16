scriptDir = fileparts(mfilename('fullpath'));
root = fileparts(fileparts(scriptDir));
addpath(fullfile(root, 'matlab', 'utils'));
addpath(fullfile(root, 'matlab', 'experiments', '04_section4_real_data'));

run_section4_real_data_matlab();
