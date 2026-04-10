function level = classifyCo2Level(co2ppm, cfg)
if co2ppm >= cfg.hotspotThresholdPpm
    level = "hotspot";
elseif co2ppm >= cfg.elevatedThresholdPpm
    level = "elevated";
else
    level = "background";
end
end
