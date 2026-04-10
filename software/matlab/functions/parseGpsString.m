function [latitude, longitude] = parseGpsString(gpsString)
% "3441.2345 13530.5678" や "N 3441.2345 E 13530.5678" などを想定

latitude = NaN;
longitude = NaN;

if isempty(gpsString)
    return;
end

parts = splitGpsTokens(gpsString);
if numel(parts) < 2
    return;
end

[latitude, nextIndex, latOk] = consumeCoordinate(parts, 1, true);
[longitude, ~, lonOk] = consumeCoordinate(parts, nextIndex, false);

if ~(latOk && lonOk)
    latitude = NaN;
    longitude = NaN;
end
end

function parts = splitGpsTokens(gpsString)
gpsText = strtrim(string(gpsString));
gpsText = replace(gpsText, ",", " ");
parts = split(gpsText);
parts = parts(strlength(parts) > 0);
end

function [value, nextIndex, isOk] = consumeCoordinate(parts, startIndex, isLatitude)
value = NaN;
nextIndex = startIndex;
isOk = false;

if startIndex > numel(parts)
    return;
end

hemisphere = "";
currentToken = upper(string(parts(startIndex)));
if isHemisphereToken(currentToken)
    hemisphere = currentToken;
    nextIndex = startIndex + 1;
else
    nextIndex = startIndex;
end

if nextIndex > numel(parts)
    return;
end

rawToken = string(parts(nextIndex));
[rawToken, attachedHemisphere] = splitAttachedHemisphere(rawToken);
if attachedHemisphere ~= ""
    hemisphere = attachedHemisphere;
end
nextIndex = nextIndex + 1;

if nextIndex <= numel(parts)
    trailingHemisphere = upper(string(parts(nextIndex)));
    if isHemisphereToken(trailingHemisphere)
        hemisphere = trailingHemisphere;
        nextIndex = nextIndex + 1;
    end
end

numericValue = str2double(rawToken);
if isnan(numericValue)
    return;
end

absoluteValue = abs(numericValue);
maxDecimalDegree = 180;
if isLatitude
    maxDecimalDegree = 90;
end

if absoluteValue > maxDecimalDegree
    degrees = floor(absoluteValue / 100);
    minutes = mod(absoluteValue, 100);
    if minutes >= 60
        return;
    end
    value = degrees + minutes / 60;
else
    value = absoluteValue;
end

if hemisphere == "S" || hemisphere == "W" || numericValue < 0
    value = -value;
end

isOk = isfinite(value);
end

function tf = isHemisphereToken(token)
tf = any(token == ["N", "S", "E", "W"]);
end

function [rawToken, hemisphere] = splitAttachedHemisphere(token)
rawToken = token;
hemisphere = "";

if strlength(token) < 1
    return;
end

firstChar = upper(extractBefore(token, 2));
lastChar = upper(extractAfter(token, strlength(token) - 1));

if isHemisphereToken(firstChar)
    hemisphere = firstChar;
    rawToken = extractAfter(token, 1);
elseif isHemisphereToken(lastChar)
    hemisphere = lastChar;
    rawToken = extractBefore(token, strlength(token));
end
end
