function write_matlab_outputs(sectionId, runs, predictions)
%WRITE_MATLAB_OUTPUTS Write raw, summary, and optional prediction CSV files.
paths = ensure_output_dirs();
sectionId = string(sectionId);
rawPath = fullfile(paths.raw, char(sectionId + "_runs.csv"));
summaryPath = fullfile(paths.summaries, char(sectionId + "_summary.csv"));
write_table_csv(runs, rawPath);
write_table_csv(summarize_matlab_runs(runs), summaryPath);
if nargin >= 3 && ~isempty(predictions)
    predPath = fullfile(paths.predictions, char(sectionId + "_predictions.csv"));
    write_table_csv(predictions, predPath);
end
end

function write_table_csv(tbl, path)
writecell([tbl.Properties.VariableNames; table2cell(tbl)], path);
end

function summary = summarize_matlab_runs(runs)
[groups, keys] = findgroups(runs(:, {'section', 'func', 'method', 'UQ'}));
summary = keys;
summary.MSE_mean = splitapply(@mean_omitnan, runs.MSE, groups);
summary.MSE_sd = splitapply(@std_omitnan, runs.MSE, groups);
summary.NLPD_mean = splitapply(@mean_omitnan, runs.NLPD, groups);
summary.NLPD_sd = splitapply(@std_omitnan, runs.NLPD, groups);
summary.Coverage_mean = splitapply(@mean_omitnan, runs.Coverage, groups);
summary.Coverage_sd = splitapply(@std_omitnan, runs.Coverage, groups);
summary.Width_mean = splitapply(@mean_omitnan, runs.Width, groups);
summary.Width_sd = splitapply(@std_omitnan, runs.Width, groups);
summary.Time_mean = splitapply(@mean_omitnan, runs.Time, groups);
summary.Time_sd = splitapply(@std_omitnan, runs.Time, groups);
end

function out = mean_omitnan(x)
x = x(isfinite(x));
if isempty(x)
    out = NaN;
else
    out = mean(x);
end
end

function out = std_omitnan(x)
x = x(isfinite(x));
if numel(x) < 2
    out = NaN;
else
    out = std(x);
end
end
