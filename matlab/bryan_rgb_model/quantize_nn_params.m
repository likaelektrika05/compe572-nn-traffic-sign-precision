function fixed = quantize_nn_params(model)
%QUANTIZE_NN_PARAMS Convert a trained 3-3-1 model to VHDL integers.
% MATLAB fix() matches the reference int32 conversion (truncate toward zero).

fixed.hiddenW = int32(fix(32 * model.W1.'));
fixed.hiddenB = int32(fix(32 * 256 * model.b1(:)));
fixed.outputW = int32(fix(32 * model.W2(:).'));
fixed.outputB = int32(fix(32 * 256 * model.b2));

fprintf('Hidden weights [one neuron per row]:\n');
disp(fixed.hiddenW);
fprintf('Hidden biases:\n');
disp(fixed.hiddenB);
fprintf('Output weights:\n');
disp(fixed.outputW);
fprintf('Output bias:\n');
disp(fixed.outputB);
end

