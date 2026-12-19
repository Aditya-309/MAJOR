function p=Preview(model,delta)
%PREVIEW Fast position preview only for a step at the fitted origin.
validateattributes(delta,{'double'},{'real','finite','scalar','>=',-model.MaxDelta,'<=',model.MaxDelta});
p=model.Nominal+cumsum(model.B*delta,1);
end
