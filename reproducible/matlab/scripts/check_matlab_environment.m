scriptDir = fileparts(mfilename('fullpath'));
root = fileparts(fileparts(scriptDir));
addpath(fullfile(root, 'matlab', 'utils'));

info = setup_repro_paths('all');
disp(info);

required = {'IP', 'IP_2D', 'GP_2D', 'CGP_monotone', 'CGP_convex', 'CGP_2D_monotone', ...
            'gp_monotonic', 'gp_pred', 'gp', 'covGP', 'covGP2', 'jitterchol'};
missing = {};
for i = 1:numel(required)
    if exist(required{i}, 'file') == 0
        missing{end+1} = required{i}; %#ok<SAGROW>
    end
end

if ~isempty(missing)
    error('Missing MATLAB dependency/function(s): %s', strjoin(missing, ', '));
end

fprintf('MATLAB environment check passed.\n');
