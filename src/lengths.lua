ins = require 'inspect'

function classof(obj)
    return getmetatable(obj)
end

function tag(class, object)
    if not class.valid(object) then
        error('Bad object for class')
    end
    setmetatable(object, class)
    return object
end

function class(classname, parent)
    local klass = { classname = classname }
    if parent then
        klass.__tostring = parent.__tostring
        klass.__add = parent.__add
        setmetatable(klass, {__index = parent })
    end    
    klass.__index = klass
    return klass
end

Length = class 'Length'

function Length.__tostring(self)
    return self[1] .. ' ' .. getmetatable(self).classname
end
function Length:toMeters()
    return tag(Meters, {self[1] * self.norm})
end
function Length.valid(obj)
    return type(obj) == 'table' 
        and #obj == 1
        and type(obj[1]) == 'number'
end
function Length.__add (a, b)
    return tag(Meters, {a:toMeters()[1] + b:toMeters()[1]}) 
end
function Length:toInches()
    return tag(Inches, {self:toMeters()[1]/Inches.norm}) 
end
function Length:new(num)
    return tag(self, {num})
end


Meters = class('Meters', Length)
Meters.toMeters = function(self) return self end

Inches = class('Inches', Length)
Inches.norm = 0.0254

a = tag(Inches, {34})
b = Inches:new(12)
c = Meters:new(100)
print(a, b) 
print(a:valid())
sum = a+b
print(sum)
print(sum:valid())
print(sum:toMeters(), sum:toInches())
print(a+b+c, (a+b+c):toInches())
