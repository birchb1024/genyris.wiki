The Importance of Identity - Units of Measure

Abstract

This essay addresses concepts of identity of objects inside programs and how values need to be identifiable so that the can be classified and assigned types. In this essay we use Lua and Genyris for showing examples. 

Author: Peter Birch

November, 2018
<!-- TOC -->

- [Anonymous Values and Equality](#anonymous-values-and-equality)
- [Forty-Two What?](#forty-two-what)
- [Units as Types](#units-as-types)
- [Adding Unit Types to Anonymous Values](#adding-unit-types-to-anonymous-values)
    - [Boxing Values in Lua Functions](#boxing-values-in-lua-functions)
    - [Boxing Values in Lua Tables](#boxing-values-in-lua-tables)
- [Values Matter](#values-matter)
        - [Footnotes](#footnotes)

<!-- /TOC -->
# Anonymous Values and Equality

Most mainstream programming languages treat atomic value types (such as numbers and strings) as anonymous. In Lua for example there is no way to discover the identity of a number. The equality operation tests only the value of the atom. Further Lua ignores the subtype and compares floats and integers quite happily.

```Lua
> 12 == 12
true
> 12 == 12.0
true
```
Languages in the Lisp family such as Scheme and Genyris have an explicit `eq?` operation which compares the address in memory of the values. This helps identify the individual values. In fact Scheme has three equality tests: `eq?`, `equal?` and `=`

Genyris can determine if two values are the same physical object:

```Lisp
> eq? 12 12
:
nil
```

To compare the values we use `equal?`

```Lisp
> equal? 42 42
:
true
```
# Forty-Two What?

Whilst abstraction is a worthy goal in many situations, in the real world values are not equal - especially numbers. Identical numbers may have distinct and incompatible meanings. Consider the expression *Act your age, not your shoe size!*

Formally age is measured in years typically and in the US, shoe sizes vary from 6 to 11. Sadly our dynamic programming languages cannot signal the units of a value, and even static typed languages would allow operations on values of mixed types. 

```Lua
-- Lua
my_shoe_size = 9
my_mental_age = my_shoe_size -- Wrong but accepted by the computer!
```
Units of measure (or lack of) in computer systems must be a serious problem, even for the smartest people working at NASA.
> NASA lost its $125-million Mars Climate Orbiter because spacecraft engineers failed to convert from English to metric measurements when exchanging vital data before the craft was launched, space agency officials said Thursday.
>
> A navigation team at the Jet Propulsion Laboratory used the metric system of millimeters and meters in its calculations, while Lockheed Martin Astronautics in Denver, which designed and built the spacecraft, provided crucial acceleration data in the English system of inches, feet and pounds.
>
>As a result, JPL engineers mistook acceleration readings measured in English units of pound-seconds for a metric measure of force called newton-seconds. - [LA Times, 1999](http://articles.latimes.com/1999/oct/01/news/mn-17288)

We assign units of measure to numeric values in almost all engineering, scientific and business pursuits. Except in the rarified world of Mathematics it's a hard to think of examples of numbers whose units are irrelevant. According to [Douglas Adams](https://blackwells.co.uk/bookshop/product/The-Hitchhikers-Guide-to-the-Galaxy-by-Douglas-Adams-Tim-Marrs-designer/9780575115347) the *Answer to the Ultimate Question of Life, The Universe, and Everything* - is 42. 

The next logical question is: Forty-two what? Is that 42 newton-seconds?

# Units as Types 

In a language designed for the purpose, such as Genyris, adding units to values is straightforward. Units are a kind of type, so it suffices to add the required type to the value. First we declare types for the units:

```Lisp
class Length()
   def .toMeters()
      raise "Oops - you called an abstract class."

class Meters(Length)
   def .toMeters() .self
```

Now we can tag the values with their units, and store the value in a variable:

```Lisp
> var y (tag Meters 1.0)
:
1.0 # Meters Bignum
```

The type is bound to that unique instance of the number 1.0.  The interpreter also prints the types of the values. We can add other similar units and provide conversion functions: 

```Lisp
class Inches(Length)
   def .toMeters()
      tag Meters (* .self 0.0254)

> var x (tag Inches 12)
:
12 # Inches Bignum
```

Now we can operate on families of units with complete safety by defining arithmetic operations which convert to a common unit, meters: 

```Lisp
Length
   def .add(other)
      tag Meters
         + (.toMeters)
            other (.toMeters)

> x(.add y)
:
1.3048 # Meters Bignum
```
Show me the code: [length.g](https://raw.githubusercontent.com/birchb1024/genyris/master/examples/length.g)

# Adding Unit Types to Anonymous Values

In the previous example it was easy to associate a type with a number since the language has unique identifiable atoms. Genyris is designed to support this. However in a language where values are anonymous, such as Lua, we need to find another technique to associate a value with its type. There are two main approaches:
* build a map which holds the value's type and which points to the value by reference,
* embed the value with it's type in some other kind of identifiable object which *can* be associated with a type (boxing).

Lets explore the first approach. We need a data structure to hold a mapping between values and types. In Lua this is a provided by a table. But first we need to define some units in tables.

```Lua
Length = { classname = 'Length'}
Inches = { classname = 'Inches'}
Meters = { classname = 'Meters'}
```
We can define the details of these units later. Now we need a mapping between values and their types, and a function to make the association. The function will ensure a value can only ever have a single type.
```Lua
value_to_type = {} -- table to store type information

function tag(class, object)
    if value_to_type[object] then
        error("Error: Object already assigned a type!")
    end
    value_to_type[object] = class 
    return object
end
```
let's create some values and assign types to them. 
```Lua
> x = tag(Inches, 12)
> y = tag(Meters, 12.0)
stdin:3: Error: Object already assigned a type!
```
But we get an error because Lua uses the `==` operation in the evaluation of table keys. When the second assigned of 12.0 is attempted, it is matched with the value for Inches already in the table. In Lua values are not identfiable by any means. Which leads to the second approach.

We can embed a value in an object which is identifiable and unique - in Lua as a closure or a table. This known as [boxing](https://en.wikipedia.org/wiki/Object_type_(object-oriented_programming)#Boxing)

> Boxing, otherwise known as wrapping, is the process of placing a primitive type within an object so that the primitive can be used as a reference object.

## Boxing Values in Lua Functions

In Lua we can use a closure as a holder for a value, however the syntax is not great since we need to call the function to extract the value. 
```Lua
> box = function () return 42 end
> box()
42
```
We could try to hide the box creation in the tag() function:
```Lua
value_to_type = {}
function tag(class, object)
    local box = function () return object end
    if value_to_type[box] then
        error("Error: Object already assigned a type!")
    end
    value_to_type[box] = class 
    return box
end
```
This allows us to obtain a value's class correctly:
```Lua
> x = tag(Inches, 12)
> y = tag(Meters, 12)
> value_to_type[x].classname
Inches
> value_to_type[y].classname
Meters
```
However the syntax for arithmetic is not what we would like because additional braces are still required:
```Lua
> x() + y()
24
```
Worse, the units have not been converted correctly. We can fix that by re-defining addition by overriding the Lua addition operator `+` using Lua *metatables*.  However in Lua all functions share the same meta-table and this will complicate coding despatch-on-type. Instead we can box the values in tables. Each can have their own meta-tables.

## Boxing Values in Lua Tables

To box a number into a table in Lua it suffices to enclose it in curly braces. This creates array with the value at position 1, which can be retrieved with the index operator:

```Lua
> boxed42 = {42}
> boxed42[1] == 42
true
```
We can leverage the meta-table features of Lua to associate the box with another table to denote type. In doing so we can redefine the arithmetic operators to achieve expected syntax.

We will write a function to create classes for the unit types - `class`[1](#complexlua). This function allocates a table which includes an `__add` function which re-defines addition, a string rendition which includes the unit name and references to the parent class:
```Lua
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
```
We need a function to tag an already boxed value with the class for its units:
```Lua
function tag(class, object)
    if not class.valid(object) then
        error('Bad object for class')
    end
    setmetatable(object, class)
    return object
end
```
We need some code to implement generic functions for lengths, a string rendition that fetches the type name from its class:
```Lua
Length = class 'Length'

function Length.__tostring(self)
    return self[1] .. ' ' .. getmetatable(self).classname
end
```
We need to classify the provided value object to ensure it is a boxed number,
```Lua
function Length.valid(obj)
    return type(obj) == 'table' 
        and #obj == 1
        and type(obj[1]) == 'number'
end
```
and a function to box number values, a function to do addition and functions for conversion of units.
```Lua
function Length:new(num)
    return tag(self, {num})
end

function Length.__add (a, b)
    return tag(Meters, {a:toMeters()[1] + b:toMeters()[1]}) 
end

function Length:toMeters()
    return tag(Meters, {self[1] * self.norm})
end

function Length:toInches()
    return tag(Inches, {self:toMeters()[1]/Inches.norm}) 
end
```
With this framework we can now declare the units:
```Lua
Meters = class('Meters', Length)
Meters.toMeters = function(self) return self end

Inches = class('Inches', Length)
Inches.norm = 0.0254
```
and manipulate values with units:

```Lua
> a = tag(Inches, {34})
> b = Inches:new(12)
> c = Meters:new(100)
> print(a, b, c)
34 Inches       12 Inches       100 Meters
> print(a+b+c, (a+b+c):toInches())
101.1684 Meters 3983.0078740157 Inches
```
And we can be certain that the units follow the boxed values as they move around within the program.
```Lua
> l = { a, b, c}
> for _,v in next, l do print(v) end
34 Inches
12 Inches
100 Meters
```

Show me the code: [length.lua](./src/length.lua)

# Values Matter

Implementing Genyris-style dynamic, multiclass types in traditional languages will require a variety of meta-programming depending upon the facilities provided. Lua is a good language for experimentation because it does not implement higher-level types or units itself, rather it provides mechanisms which allow the programmer to add them in their preferred style.  

Languages which treat values as unique are safer than those with anonymous values because it is easier (nay possible) to correctly manage units of measure (and other types) so essential in real-world computation. Some languages (such as C#, Java) provide automated boxing and un-boxing which acknowledge the need to make values referable.  However even languages such as Common Lisp which have referable values do not provide an easy way to assign new types to values. 

This is why all Genyris values are first-class in that they are both referable and typeable. They can be uniquely identified and tagged with user-defined types in addition to the underlying physical type.

### Footnotes

<a name="complexlua">1.</a> This Lua code is quite complex, explanations are available in the book [Programming in Lua](https://www.lua.org/pil/13.html).








  











