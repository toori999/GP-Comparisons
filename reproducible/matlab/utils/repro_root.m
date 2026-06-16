function root = repro_root()
%REPRO_ROOT Return the absolute path to the reproducible folder.
thisFile = mfilename('fullpath');
root = fileparts(fileparts(fileparts(thisFile)));
end
