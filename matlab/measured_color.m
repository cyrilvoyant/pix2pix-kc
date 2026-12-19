function c = measured_color()
%MEASURED_COLOR  Colour of the measured curve: black on a light background, white on a dark one.
if mean(get(gca, 'Color')) < 0.5, c = [0.95 0.95 0.95]; else, c = [0 0 0]; end
end
