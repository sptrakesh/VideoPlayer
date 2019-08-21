//
//  UrlExtension.swift
//  VideoPlayer
//
//  Created by Rakesh on 20/08/2019.
//  Copyright © 2019 Sans Pareil Technologies. All rights reserved.
//

import Foundation

extension URL {
  var attributes: [FileAttributeKey : Any]? {
    do {
      return try FileManager.default.attributesOfItem(atPath: path)
    } catch let error as NSError {
      print("FileAttribute error: \(error)")
    }
    return nil
  }
  
  var fileSize: UInt64 {
    return attributes?[.size] as? UInt64 ?? UInt64(0)
  }
  
  var fileSizeString: String {
    return ByteCountFormatter.string(fromByteCount: Int64(fileSize), countStyle: .file)
  }
  
  var modificationDate: Date? {
    return attributes?[.modificationDate] as? Date
  }

  var isDirectory: Bool? {
    var isDir : ObjCBool = false
    if FileManager.default.fileExists(atPath: path, isDirectory: &isDir)
    {
      return isDir.boolValue
    }

    return false
  }
}
