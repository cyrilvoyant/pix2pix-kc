function Y = elm_predict(model, history, k, days, W, b)
%ELM_PREDICT  ELM forecast of the 24 horizons (+15 min ... +6 h) for one model.
%   history : N x 96, the last 96 values of kc_input (24 h), most recent last; k : N x 1 origin steps.
%   model   : fields seed, mean, scale, cap, mu (1 x 24), sd (1 x 24), beta (width x 24).
%   Y       : N x 24.
%   x = (history - mean) / scale ;  H = max(0, [x, clocks(k)] W' + b') ;  Y = (H beta) .* sd + mu,
%   clipped to [0, cap].
if nargin < 5, [W, b] = elm_layer(model.seed, size(model.beta, 1)); end
x = (double(history) - double(model.mean)) / double(model.scale);
H = max(0, [x, calendar_clocks(k, days)] * W' + b');
Y = (H * double(model.beta)) .* double(model.sd(:))' + double(model.mu(:))';
Y = min(max(Y, 0), double(model.cap));
end
