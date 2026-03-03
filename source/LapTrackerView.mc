import Toybox.WatchUi;
import Toybox.Graphics;
import Toybox.Activity;
import Toybox.Lang;
import Toybox.System;
import Toybox.Math;

class LapTrackerView extends WatchUi.DataField {

    hidden var lapTimes as Array<Number> = [];
    hidden var lapDistances as Array<Float> = [];

    hidden var lapStartTime as Number = 0;
    hidden var lapStartDistance as Float = 0.0f;

    hidden var currentTimerTime as Number = 0;
    hidden var currentDistance as Float = 0.0f;
    hidden var timerRunning as Boolean = false;

    hidden var rowHeight as Number = 0;
    hidden var maxVisibleLaps as Number = 0;
    hidden var headerFont as FontDefinition = Graphics.FONT_XTINY;
    hidden var dataFont as FontDefinition = Graphics.FONT_XTINY;

    hidden var fieldWidth as Number = 0;
    hidden var fieldHeight as Number = 0;
    hidden var isRound as Boolean = false;

    function initialize() {
        DataField.initialize();
    }

    function onLayout(dc as Dc) as Void {
        fieldWidth = dc.getWidth();
        fieldHeight = dc.getHeight();

        var settings = System.getDeviceSettings();
        isRound = (settings.screenShape == System.SCREEN_SHAPE_ROUND);

        if (fieldHeight > 300) {
            dataFont = Graphics.FONT_TINY;
            headerFont = Graphics.FONT_XTINY;
        } else {
            dataFont = Graphics.FONT_XTINY;
            headerFont = Graphics.FONT_XTINY;
        }

        rowHeight = dc.getFontHeight(dataFont) + 2;
    }

    // For a round display, get the left X inset at a given Y so content
    // stays inside the circle.  Returns 0 for rectangular screens.
    hidden function getLeftInset(y as Number) as Number {
        if (!isRound) {
            return 4;
        }
        var r = fieldWidth / 2;
        var dy = (y - r).abs();
        if (dy >= r) {
            return r;
        }
        // x = r - sqrt(r*r - dy*dy)  + small padding
        var inset = r - Math.sqrt((r * r - dy * dy).toFloat()).toNumber();
        return inset + 4;
    }

    hidden function getRightInset(y as Number) as Number {
        if (!isRound) {
            return fieldWidth - 4;
        }
        var r = fieldWidth / 2;
        var dy = (y - r).abs();
        if (dy >= r) {
            return r;
        }
        var inset = r - Math.sqrt((r * r - dy * dy).toFloat()).toNumber();
        return fieldWidth - inset - 4;
    }

    function compute(info as Activity.Info) as Void {
        if (info.timerTime != null) {
            currentTimerTime = info.timerTime as Number;
            timerRunning = true;
        }
        if (info.elapsedDistance != null) {
            currentDistance = info.elapsedDistance as Float;
        }
    }

    function onTimerLap() as Void {
        var lapTime = currentTimerTime - lapStartTime;
        var lapDist = currentDistance - lapStartDistance;

        lapTimes.add(lapTime);
        lapDistances.add(lapDist);

        lapStartTime = currentTimerTime;
        lapStartDistance = currentDistance;
    }

    function onTimerStart() as Void {
        if (lapTimes.size() == 0) {
            lapStartTime = 0;
            lapStartDistance = 0.0f;
        }
        timerRunning = true;
    }

    function onTimerReset() as Void {
        lapTimes = [] as Array<Number>;
        lapDistances = [] as Array<Float>;
        lapStartTime = 0;
        lapStartDistance = 0.0f;
        currentTimerTime = 0;
        currentDistance = 0.0f;
        timerRunning = false;
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();

        // Ensure layout is ready
        if (fieldWidth == 0) {
            fieldWidth = w;
            fieldHeight = h;
            var settings = System.getDeviceSettings();
            isRound = (settings.screenShape == System.SCREEN_SHAPE_ROUND);
            if (h > 300) {
                dataFont = Graphics.FONT_TINY;
            }
            rowHeight = dc.getFontHeight(dataFont) + 2;
        }

        var bgColor = getBackgroundColor();
        var fgColor = (bgColor == Graphics.COLOR_BLACK) ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
        var dimColor = (bgColor == Graphics.COLOR_BLACK) ? Graphics.COLOR_LT_GRAY : Graphics.COLOR_DK_GRAY;
        var highlightColor = Graphics.COLOR_BLUE;

        dc.setColor(bgColor, bgColor);
        dc.clear();

        // For round displays, start content where the chord is wide enough
        var headerHeight = dc.getFontHeight(headerFont);
        var topPad = isRound ? (h * 0.12).toNumber() : 2;

        // Figure out how many completed laps fit below the header + current lap
        var contentStart = topPad + headerHeight + 2 + rowHeight + 2;
        var bottomPad = isRound ? (h * 0.06).toNumber() : 2;
        var availableForLaps = h - contentStart - bottomPad;
        maxVisibleLaps = availableForLaps / rowHeight;
        if (maxVisibleLaps < 1) {
            maxVisibleLaps = 1;
        }

        var y = topPad;

        // Use three fixed column centers relative to screen center
        var cx = w / 2;
        var col1 = cx - (w * 0.28).toNumber();  // # column
        var col2 = cx - (w * 0.05).toNumber();  // Time column
        var col3 = cx + (w * 0.22).toNumber();  // Dist column

        // --- Header row ---
        var leftX = getLeftInset(y + headerHeight / 2);
        var rightX = getRightInset(y + headerHeight / 2);
        dc.setColor(dimColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(col1, y, headerFont, "#", Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(col2, y, headerFont, "Time", Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(col3, y, headerFont, "Dist", Graphics.TEXT_JUSTIFY_CENTER);
        y += headerHeight;

        // Separator
        dc.drawLine(leftX, y, rightX, y);
        y += 2;

        // --- Current (in-progress) lap ---
        var currentLapNum = lapTimes.size() + 1;
        var currentLapTime = currentTimerTime - lapStartTime;
        var currentLapDist = currentDistance - lapStartDistance;

        dc.setColor(highlightColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(col1, y, dataFont, currentLapNum.toString(), Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(col2, y, dataFont, formatTime(currentLapTime), Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(col3, y, dataFont, formatDistance(currentLapDist), Graphics.TEXT_JUSTIFY_CENTER);
        y += rowHeight;

        // Separator
        leftX = getLeftInset(y);
        rightX = getRightInset(y);
        dc.setColor(dimColor, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(leftX, y, rightX, y);
        y += 2;

        // --- Completed laps (most recent first) ---
        var totalLaps = lapTimes.size();
        var lapsDrawn = 0;

        dc.setColor(fgColor, Graphics.COLOR_TRANSPARENT);

        for (var i = totalLaps - 1; i >= 0 && lapsDrawn < maxVisibleLaps; i--) {
            var lapNum = i + 1;
            dc.drawText(col1, y, dataFont, lapNum.toString(), Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(col2, y, dataFont, formatTime(lapTimes[i] as Number), Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(col3, y, dataFont, formatDistance(lapDistances[i] as Float), Graphics.TEXT_JUSTIFY_CENTER);
            y += rowHeight;
            lapsDrawn++;
        }

        // Hint when no activity
        if (totalLaps == 0 && !timerRunning) {
            dc.setColor(dimColor, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, h / 2 + rowHeight, Graphics.FONT_SMALL, "Start activity", Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    hidden function formatTime(ms as Number) as String {
        var totalSeconds = (ms / 1000).toNumber();
        var hours = totalSeconds / 3600;
        var minutes = (totalSeconds % 3600) / 60;
        var seconds = totalSeconds % 60;

        if (hours > 0) {
            return hours.toString() + ":" + padTwo(minutes) + ":" + padTwo(seconds);
        } else {
            return minutes.toString() + ":" + padTwo(seconds);
        }
    }

    hidden function formatDistance(meters as Float) as String {
        var dist = meters / 1000.0f;

        var settings = System.getDeviceSettings();
        if (settings.distanceUnits == System.UNIT_STATUTE) {
            dist = meters / 1609.344f;
        }

        if (dist < 10.0f) {
            return dist.format("%.2f");
        } else if (dist < 100.0f) {
            return dist.format("%.1f");
        } else {
            return dist.format("%.0f");
        }
    }

    hidden function padTwo(n as Number) as String {
        if (n < 10) {
            return "0" + n.toString();
        }
        return n.toString();
    }
}
