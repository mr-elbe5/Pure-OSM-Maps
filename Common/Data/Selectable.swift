/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// An object that can be selected in a list.
/// - Note: Currently no type conforms to it. `Mappoint` has its own
///   `selected` property and `MapPointList` its own selection helpers.
protocol Selectable: AnyObject{

    /// Whether the object is selected.
    var selected: Bool  { get set }

}

/// A list of selectable objects with selection helpers.
typealias SelectableList<T: Selectable> = Array<T>

extension SelectableList{

    var allSelected: Bool{
        get{
            allSatisfy({
                $0.selected
            })
        }
    }
    
    var allUnselected: Bool{
        get{
            allSatisfy({
                !$0.selected
            })
        }
    }
    
    var anySelected: Bool{
        get{
            !allUnselected
        }
    }
    
    mutating func selectAll(){
        for item in self{
            item.selected = true
        }
    }
    
    mutating func deselectAll(){
        for item in self{
            item.selected = false
        }
    }
    
    mutating func toggleSelection(){
        var selected = false
        for item in self{
            if item.selected{
                selected = true
                break
            }
        }
        for item in self{
            item.selected = !selected
        }
    }
    
}



