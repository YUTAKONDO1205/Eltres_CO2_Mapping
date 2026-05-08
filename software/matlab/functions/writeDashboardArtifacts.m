function writeDashboardArtifacts(snapshot, cfg)
if isfield(cfg, 'dashboardJsonPath') && strlength(string(cfg.dashboardJsonPath)) > 0
    dashboardJsonPath = string(cfg.dashboardJsonPath);
    ensureParentFolder(dashboardJsonPath);
    jsonText = jsonencode(snapshot, PrettyPrint = true);
    writeTextFile(dashboardJsonPath, jsonText);
end

if isfield(cfg, 'exportCsvPath') && strlength(string(cfg.exportCsvPath)) > 0
    exportCsvPath = string(cfg.exportCsvPath);
    ensureParentFolder(exportCsvPath);
    sampleTable = samplesToTable(snapshot.map.samples);
    writetable(sampleTable, exportCsvPath);
end
end

function sampleTable = samplesToTable(samples)
variableNames = { ...
    'id', 'timestamp', 'gpsTimestamp', 'co2Timestamp', ...
    'latitude', 'longitude', 'co2ppm', 'classification', ...
    'excessOverSuburbanPpm', 'excessOverCleanAirPpm', 'improvementPotentialPct'};

if isempty(samples)
    sampleTable = cell2table(cell(0, numel(variableNames)), 'VariableNames', variableNames);
    return;
end

sampleTable = struct2table(samples);
end

function ensureParentFolder(filePath)
parentFolder = fileparts(char(filePath));
if strlength(string(parentFolder)) == 0
    return;
end

if ~isfolder(parentFolder)
    mkdir(parentFolder);
end
end

function writeTextFile(filePath, textValue)
% Web 側の fetch が書き込み途中の壊れた JSON を読まないように、
% 一時ファイルへ書いてから rename することで擬似アトミックに更新する。
filePathChar = char(filePath);
tempPath = [filePathChar, '.tmp'];

fileId = fopen(tempPath, 'w');
if fileId == -1
    error('writeDashboardArtifacts:openFailed', '書き込み用ファイルを開けませんでした: %s', tempPath);
end
cleaner = onCleanup(@() fclose(fileId));
fprintf(fileId, '%s', textValue);
clear cleaner;

[ok, msg] = movefile(tempPath, filePathChar, 'f');
if ~ok
    error('writeDashboardArtifacts:renameFailed', '一時ファイルの置換に失敗しました: %s', msg);
end
end
