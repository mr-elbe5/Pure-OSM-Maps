/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import SwiftUI
import UniformTypeIdentifiers

extension UIImage{
    
    /// Scales an image down so that it fits in a `size` × `size` square,
    /// keeping the aspect ratio. Smaller images are returned unchanged.
    static func createResizedImage(of img: UIImage?, size: CGFloat) -> UIImage?{
        if let img = img{
            if (img.size.width<=size) && (img.size.height<=size) {
                return img
            }
            let widthRatio = size/img.size.width
            let heightRatio = size/img.size.height
            let ratio = min(widthRatio,heightRatio)
            let newWidth = floor(img.size.width * ratio)
            let newHeight = floor(img.size.height * ratio)
            let rect = CGRect(x: 0, y: 0, width: newWidth, height: newHeight)
            UIGraphicsBeginImageContextWithOptions(rect.size, false, 1.0)
            img.draw(in: rect)
            let image = UIGraphicsGetImageFromCurrentImageContext()
            UIGraphicsEndImageContext()
            return image
        }
        return nil
    }

    static func getJpegData(from image: UIImage?) -> Data?{
        guard let image else { return nil }
        return  image.jpegData(compressionQuality: 0.85)
    }
}

/// Lets images be shared and dragged as PNG or JPEG.
extension UIImage: @retroactive Transferable {
    
    public static var transferRepresentation: some TransferRepresentation {
        
        DataRepresentation(exportedContentType: .png) { image in
            if let pngData = image.pngData() {
                return pngData
            } else {
                throw ConversionError.failedToConvertToPNG
            }
        }
        
        DataRepresentation(exportedContentType: .jpeg) { image in
            if let jpegData = image.jpegData(compressionQuality: 0.85) {
                return jpegData
            } else {
                throw ConversionError.failedToConvertToJPEG
            }
        }
    }
    
    enum ConversionError: Error {
        case failedToConvertToJPEG
        case failedToConvertToPNG
    }
}
