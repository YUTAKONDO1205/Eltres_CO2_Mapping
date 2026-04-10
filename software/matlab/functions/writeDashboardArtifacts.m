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
fileId = fopen(filePath, 'w');
cleaner = onCleanup(@() fclose(fileId));
fprintf(fileId, '%s', textValue);
end
