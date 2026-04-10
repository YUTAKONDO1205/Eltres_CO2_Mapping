function state = loadLiveState(cfg)
state = initializeLiveState();

if ~isfield(cfg, 'stateFilePath') || strlength(string(cfg.stateFilePath)) == 0
    return;
end

stateFilePath = string(cfg.stateFilePath);
if ~isfile(stateFilePath)
    return;
end

loadedData = load(stateFilePath);
if isfield(loadedData, 'state')
    state = mergeStateStructs(state, loadedData.state);
else
    state = mergeStateStructs(state, loadedData);
end
end

function mergedState = mergeStateStructs(defaultState, candidateState)
mergedState = defaultState;

if ~isstruct(candidateState)
    return;
end

for fieldName = string(fieldnames(defaultState))'
    charField = char(fieldName);
    if isfield(candidateState, charField) && ~isempty(candidateState.(charField))
        mergedState.(charField) = candidateState.(charField);
    end
end

if ~isstruct(mergedState.samples)
    mergedState.samples = defaultState.samples;
end

if ~isstruct(mergedState.pendingGps)
    mergedState.pendingGps = defaultState.pendingGps;
end

if ~isstruct(mergedState.pendingCo2)
    mergedState.pendingCo2 = defaultState.pendingCo2;
end

mergedState.lastPayloadFingerprint = string(mergedState.lastPayloadFingerprint);
mergedState.lastPairedFingerprint = string(mergedState.lastPairedFingerprint);
end
