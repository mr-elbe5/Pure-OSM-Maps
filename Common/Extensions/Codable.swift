/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// JSON decoding helpers. Dates are expected in ISO 8601. Errors are logged
/// and return `nil`.
extension Decodable{

    /// Decodes from Base64-encoded JSON (see `serialize()`).
    static func deserialize<T: Decodable>(encoded : String) -> T?{
        if let data = Data(base64Encoded: encoded){
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            do{
                let result:T = try decoder.decode(T.self, from : data)
                return result
            }
            catch (let err){
                print(err.localizedDescription)
            }
        }
        return nil
    }
    
    /// Decodes from a JSON string.
    static func fromJSON<T: Decodable>(encoded : String) -> T?{
        if let data =  encoded.data(using: .utf8){
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            do{
                let result:T = try decoder.decode(T.self, from : data)
                return result
            }
            catch (let err){
                print(err.localizedDescription)
            }
        }
        return nil
    }
    
}

/// JSON encoding helpers: pretty-printed, ISO 8601 dates. On failure they
/// return an empty string.
extension Encodable{

    /// Encodes as JSON and then Base64.
    func serialize() -> String{
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        encoder.dateEncodingStrategy = .iso8601
        if let json = try? encoder.encode(self).base64EncodedString(){
            return json
        }
        return ""
    }
    
    /// Encodes as a JSON string. Used for saved state (``StatusManager``) and
    /// most Watch messages.
    func toJSON() -> String{
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(self){
            if let s = String(data:data, encoding: .utf8){
                return s
            }
        }
        return ""
    }
    
}
