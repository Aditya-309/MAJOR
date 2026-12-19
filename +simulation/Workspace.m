function p = Workspace()
%WORKSPACE Reserve an isolated, never reused local working directory.
p = simulation.SafePath('work', ['w' char(java.util.UUID.randomUUID())]);
assert(java.io.File(p).mkdirs(),'Simulation:Work:Reserve','Cannot reserve workspace.');
end
