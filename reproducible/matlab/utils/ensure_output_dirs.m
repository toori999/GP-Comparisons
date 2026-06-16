function paths = ensure_output_dirs()
%ENSURE_OUTPUT_DIRS Create the standard output directories.
root = repro_root();
names = {'raw', 'summaries', 'predictions', 'tables', 'figures', 'generated_data'};
paths = struct();
for i = 1:numel(names)
    p = fullfile(root, 'outputs', names{i});
    if ~exist(p, 'dir')
        mkdir(p);
    end
    paths.(names{i}) = p;
end
end
