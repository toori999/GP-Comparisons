function info = setup_repro_paths(toolboxes)
%SETUP_REPRO_PATHS Add reproducible MATLAB code and external toolbox paths.
%
% toolboxes can be "all", "CGP", "gpstuff", or a cell array of those names.
if nargin < 1 || isempty(toolboxes)
    toolboxes = {'all'};
elseif ischar(toolboxes) || isstring(toolboxes)
    toolboxes = cellstr(toolboxes);
end

root = repro_root();
addpath(fullfile(root, 'matlab', 'utils'));
addpath(fullfile(root, 'matlab', 'methods'));

wantAll = any(strcmpi(toolboxes, 'all'));
wantCGP = wantAll || any(strcmpi(toolboxes, 'CGP'));
wantGpstuff = wantAll || any(strcmpi(toolboxes, 'gpstuff'));

externalRoot = getenv('GP_COMPARISON_MATLAB_TOOLBOX_ROOT');
info = struct('root', root, 'CGP', '', 'gpstuff', '');

if wantCGP
    cgpCandidates = {fullfile(root, 'third_party', 'matlab', 'CGP')};
    if ~isempty(externalRoot)
        cgpCandidates{end + 1} = fullfile(externalRoot, 'CGP');
    end
    cgpRoot = first_existing_dir(cgpCandidates);
    if isempty(cgpRoot)
        warning('CGP toolbox not found. CGP methods will not run.');
    else
        addpath(genpath(cgpRoot));
        startupFile = fullfile(cgpRoot, 'startup.m');
        if exist(startupFile, 'file')
            run(startupFile);
        end
        info.CGP = cgpRoot;
    end
end

if wantGpstuff
    gpstuffCandidates = {fullfile(root, 'third_party', 'matlab', 'gpstuff')};
    if ~isempty(externalRoot)
        gpstuffCandidates{end + 1} = fullfile(externalRoot, 'gpstuff');
    end
    gpstuffRoot = first_existing_dir(gpstuffCandidates);
    if isempty(gpstuffRoot)
        warning('gpstuff toolbox not found. IP methods will not run.');
    else
        startupFile = fullfile(gpstuffRoot, 'startup.m');
        if exist(startupFile, 'file')
            run(startupFile);
        else
            addpath(genpath(gpstuffRoot));
        end
        info.gpstuff = gpstuffRoot;
    end
end

% Keep reproducible compatibility helpers ahead of external toolboxes.
addpath(fullfile(root, 'matlab', 'utils'));
addpath(fullfile(root, 'matlab', 'methods'));
end

function path = first_existing_dir(candidates)
path = '';
for i = 1:numel(candidates)
    if exist(candidates{i}, 'dir')
        path = candidates{i};
        return;
    end
end
end
