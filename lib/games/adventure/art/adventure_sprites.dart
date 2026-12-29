import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

// Pixel-boy / Sparklin Labs Superpowers Asset Packs, CC0 1.0.
// Source PNGs and hashes in docs/asset-provenance.md.
const _raw = <String, (int, int, String)>{
  'robot': (
    22,
    17,
    'AAAAAAAAAAAybIMAMmyDADJsgwAybIMAMmyDAAAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/MmyDADJsgwAybIMAMmyDADJsgwAAAAAAAAAAAK4xUgCuMVIArjFSAK4xUgAAAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/64xUgCuMVIArjFSAK4xUgCuMVIArjFSAK4xUgAAAAD/AAAA/75nTf++Z03/rjFS/75nTf++Z03/vmdN/75nTf++Z03/vmdN/64xUv++Z03/vmdN/wAAAP8AAAD/rjFSAK4xUgCuMVIArjFSAK4xUgAAAAD/AAAA/75nTf++Z03/rjFS/75nTf++Z03/vmdN/75nTf++Z03/vmdN/75nTf++Z03/rjFS/75nTf++Z03/AAAA/wAAAP+uMVIArjFSAL5nTQAAAAD/AAAA/75nTf++Z03/rjFS/75nTf++Z03/2Pu6/9j7uv/Y+7r/2Pu6/9j7uv/Y+7r/vmdN/75nTf+uMVL/vmdN/75nTf8AAAD/AAAA/75nTQAAAAD/AAAA/75nTf++Z03/2Pu6/75nTf++Z03/2Pu6/9j7uv/Y+7r/2Pu6/9j7uv/Y+7r/2Pu6/9j7uv++Z03/vmdN/9j7uv++Z03/vmdN/wAAAP8AAAD/AAAA/wAAAP++Z03/2Pu6/9j7uv++Z03/vmdN/9j7uv/Y+7r/2Pu6/9j7uv/Y+7r/2Pu6/9j7uv/Y+7r/vmdN/75nTf/Y+7r/2Pu6/75nTf8AAAD/AAAA/wAAAP8AAAD/vmdN/9j7uv/Y+7r/vmdN/75nTf/Y+7r/2Pu6/9j7uv/Y+7r/2Pu6/9j7uv/Y+7r/2Pu6/75nTf++Z03/2Pu6/9j7uv++Z03/AAAA/wAAAP8AAAD/AAAA/75nTf/Y+7r/2Pu6/64xUv++Z03/vmdN/9j7uv/Y+7r/2Pu6/9j7uv/Y+7r/2Pu6/75nTf++Z03/rjFS/9j7uv/Y+7r/vmdN/wAAAP8AAAD/AAAA/wAAAP++Z03/2Pu6/75nTf+uMVL/vmdN/75nTf++Z03/vmdN/75nTf++Z03/vmdN/75nTf++Z03/vmdN/64xUv++Z03/2Pu6/75nTf8AAAD/AAAA/wAAAP8AAAD/vmdN/75nTf++Z03/JpG5/yaRuf8mkbn/JpG5/yaRuf++Z03/vmdN/yaRuf8mkbn/JpG5/yaRuf8mkbn/vmdN/75nTf++Z03/AAAA/wAAAP8AAAD/AAAA/75nTf++Z03/JpG5/yaRuf8AAAD/AAAA/wAAAP8mkbn/JpG5/yaRuf8mkbn/AAAA/wAAAP8AAAD/JpG5/yaRuf++Z03/vmdN/wAAAP8AAAD/AAAA/wAAAP8AAAD/JpG5/yaRuf8AAAD/AAAA/wAAAP8AAAD/AAAA/yaRuf8mkbn/AAAA/wAAAP8AAAD/AAAA/wAAAP8mkbn/JpG5/wAAAP8AAAD/AAAA/64xUgAAAAD/AAAA/yaRuf8mkbn/AAAA/wAAAP8AAAD/AAAA/wAAAP8mkbn/JpG5/wAAAP8AAAD/AAAA/wAAAP8AAAD/JpG5/yaRuf8AAAD/AAAA/64xUgC+Z00ArjFSAAAAAP8AAAD/JpG5/yaRuf8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/JpG5/yaRuf8AAAD/AAAA/64xUgC+Z00AvmdNAK4xUgCuMVIAAAAA/wAAAP8mkbn/JpG5/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/JpG5/yaRuf8AAAD/AAAA/64xUgCuMVIAvmdNAL5nTQC+Z00AvmdNAK4xUgCuMVIArjFSAK4xUgCuMVIArjFSAAAAAP8AAAD/AAAA/wAAAP+uMVIArjFSAK4xUgCuMVIArjFSAK4xUgC+Z00AvmdNAL5nTQA=',
  ),
  'body': (
    38,
    34,
    '////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AAAAAP8AAAD/AAAA/wAAAP////8A////AP///wD///8AAAAA/wAAAP8AAAD/AAAA/////wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wAAAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP////8A////AAAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AAAAAP8AAAD/MmyD/zJsg/8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8ybIP/MmyD/wAAAP8AAAD/////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AAAAAP8AAAD/AAAA/wAAAP8ybIP/MmyD/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/zJsg/8ybIP/AAAA/wAAAP8AAAD/AAAA/////wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wAAAAD/AAAA/wAAAP8AAAD/JpG5/yaRuf8mkbn/JpG5/yaRuf8mkbn/JpG5/yaRuf8mkbn/JpG5/yaRuf8mkbn/AAAA/wAAAP8AAAD/AAAA/////wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8AAAAA/wAAAP8AAAD/JpG5/47H3f+Ox93/PaTN/z2kzf8mkbn/JpG5/yaRuf8mkbn/JpG5/yaRuf89pM3/PaTN/47H3f+Ox93/JpG5/wAAAP8AAAD/AAAA/////wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wAAAAD/AAAA/yaRuf89pM3/jsfd/47H3f89pM3/PaTN/yaRuf8mkbn/JpG5/yaRuf8mkbn/JpG5/z2kzf89pM3/jsfd/47H3f89pM3/JpG5/wAAAP8AAAD/////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8AAAAA/wAAAP8AAAD/JpG5/z2kzf89pM3/PaTN/z2kzf8mkbn/JpG5/yaRuf8mkbn/JpG5/yaRuf8mkbn/JpG5/z2kzf89pM3/PaTN/z2kzf8mkbn/AAAA/wAAAP8AAAD/////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wAAAAD/AAAA/wAAAP8ybIP/MmyD/zJsg/8ybIP/MmyD/zJsg/8ybIP/MmyD/zJsg/8ybIP/MmyD/zJsg/8ybIP/MmyD/zJsg/8ybIP/MmyD/zJsg/8AAAD/AAAA/wAAAP////8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wAAAAD/AAAA/wAAAP8AAAD/AAAA/zJsg/8ybIP/MmyD/zJsg/8ybIP/WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/8ybIP/MmyD/zJsg/8ybIP/MmyD/wAAAP8AAAD/AAAA/wAAAP8AAAD/////AP///wD///8A////AP///wD///8A////AP///wAAAAD/AAAA/wAAAP8AAAD/AAAA/64xUv+uMVL/rjFS/64xUv9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/64xUv+uMVL/rjFS/64xUv8AAAD/AAAA/wAAAP8AAAD/AAAA/////wD///8A////AP///wD///8AAAAA/wAAAP8AAAD/rjFS/64xUv+uMVL/rjFS/64xUv+uMVL/WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/64xUv+uMVL/rjFS/64xUv+uMVL/rjFS/wAAAP8AAAD/AAAA/////wD///8A////AAAAAP8AAAD/AAAA/64xUv+uMVL/vmdN/75nTf+uMVL/rjFS/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/64xUv+uMVL/vmdN/75nTf+uMVL/rjFS/wAAAP8AAAD/AAAA/////wD///8AAAAA/wAAAP+uMVL/vmdN/75nTf++Z03/vmdN/75nTf9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/75nTf++Z03/vmdN/75nTf++Z03/rjFS/wAAAP8AAAD/////AAAAAP8AAAD/rjFS/64xUv++Z03/vmdN/75nTf++Z03/WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/75nTf++Z03/vmdN/75nTf+uMVL/rjFS/wAAAP8AAAD/AAAA/wAAAP+uMVL/2Pu6/9j7uv++Z03/vmdN/75nTf9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//vmdN/75nTf++Z03/2Pu6/9j7uv+uMVL/AAAA/wAAAP8AAAD/AAAA/64xUv/Y+7r/2Pu6/75nTf++Z03/vmdN/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/++Z03/vmdN/75nTf/Y+7r/2Pu6/64xUv8AAAD/AAAA/wAAAP8AAAD/rjFS/9j7uv++Z03/vmdN/75nTf++Z03/WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/75nTf++Z03/vmdN/75nTf/Y+7r/rjFS/wAAAP8AAAD/AAAA/wAAAP+uMVL/2Pu6/75nTf++Z03/vmdN/75nTf9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//vmdN/75nTf++Z03/vmdN/9j7uv+uMVL/AAAA/wAAAP8AAAD/AAAA/64xUv++Z03/vmdN/75nTf++Z03/vmdN/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/++Z03/vmdN/75nTf++Z03/vmdN/64xUv8AAAD/AAAA/wAAAP8AAAD/rjFS/75nTf++Z03/vmdN/75nTf++Z03/WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/75nTf++Z03/vmdN/75nTf++Z03/rjFS/wAAAP8AAAD/AAAA/wAAAP+uMVL/vmdN/75nTf++Z03/vmdN/75nTf9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//vmdN/75nTf++Z03/vmdN/75nTf+uMVL/AAAA/wAAAP8AAAD/AAAA/64xUv++Z03/vmdN/75nTf++Z03/vmdN/64xUv9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/64xUv++Z03/vmdN/75nTf++Z03/vmdN/64xUv8AAAD/AAAA/wAAAP8AAAD/rjFS/64xUv++Z03/vmdN/75nTf++Z03/vmdN/64xUv9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/+uMVL/vmdN/75nTf++Z03/vmdN/75nTf+uMVL/rjFS/wAAAP8AAAD/AAAA/wAAAP+uMVL/rjFS/75nTf++Z03/vmdN/75nTf++Z03/rjFS/64xUv9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//WSkv/1kpL/9ZKS//rjFS/64xUv++Z03/vmdN/75nTf++Z03/vmdN/64xUv+uMVL/AAAA/wAAAP////8AAAAA/wAAAP+uMVL/rjFS/75nTf++Z03/vmdN/75nTf++Z03/vmdN/64xUv+uMVL/rjFS/64xUv+uMVL/rjFS/1kpL/9ZKS//WSkv/1kpL/+uMVL/rjFS/64xUv+uMVL/rjFS/64xUv++Z03/vmdN/75nTf++Z03/vmdN/75nTf+uMVL/rjFS/wAAAP8AAAD/////AP///wAAAAD/AAAA/64xUv+uMVL/rjFS/75nTf++Z03/vmdN/75nTf++Z03/rjFS/64xUv+uMVL/rjFS/64xUv+uMVL/rjFS/64xUv+uMVL/rjFS/64xUv+uMVL/rjFS/64xUv+uMVL/rjFS/75nTf++Z03/vmdN/75nTf++Z03/rjFS/64xUv+uMVL/AAAA/wAAAP////8A////AP///wAAAAD/AAAA/64xUv+uMVL/rjFS/75nTf++Z03/vmdN/75nTf++Z03/vmdN/75nTf++Z03/vmdN/75nTf+uMVL/rjFS/64xUv+uMVL/vmdN/75nTf++Z03/vmdN/75nTf++Z03/vmdN/75nTf++Z03/vmdN/64xUv+uMVL/rjFS/wAAAP8AAAD/////AP///wD///8A////AP///wAAAAD/AAAA/64xUv+uMVL/rjFS/64xUv++Z03/vmdN/9j7uv/Y+7r/2Pu6/9j7uv++Z03/vmdN/75nTf+uMVL/rjFS/75nTf++Z03/vmdN/9j7uv/Y+7r/2Pu6/9j7uv++Z03/vmdN/64xUv+uMVL/rjFS/64xUv8AAAD/AAAA/////wD///8A////AP///wD///8A////AP///wAAAAD/AAAA/wAAAP+uMVL/rjFS/64xUv+uMVL/rjFS/9j7uv/Y+7r/2Pu6/75nTf++Z03/vmdN/64xUv+uMVL/vmdN/75nTf++Z03/2Pu6/9j7uv/Y+7r/rjFS/64xUv+uMVL/rjFS/64xUv8AAAD/AAAA/wAAAP////8A////AP///wD///8A////AP///wD///8A////AP///wAAAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8mkbn/JpG5/yaRuf++Z03/vmdN/75nTf++Z03/JpG5/yaRuf++Z03/vmdN/75nTf++Z03/JpG5/yaRuf8mkbn/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wAAAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/yaRuf8mkbn/JpG5/yaRuf8mkbn/JpG5/yaRuf8mkbn/JpG5/yaRuf8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8AAAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AAAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wA=',
  ),
  'cursor': (
    19,
    19,
    '////AP///wD///8A////AP///wD///8A////AP///wD//vv///77///++/////8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A//77///++////vv/////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP/++////vv///77/////wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD//vv///77///++/////8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A//77///++////vv/////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD//vv///77///++////vv///77/////wD///8A////AP///wD///8A////AP///wD///8A////AP/++////vv///77///++////vv///77///++////vv///77///++/////8A////AP///wD///8A////AP///wD///8A////AP///wD//vv///77///++////vv///77///++////vv///77///++////vv/////AP///wD///8A////AP///wD///8A////AP///wD///8A//77///++////vv///77///++/////8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP/++////vv///77/////wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD//vv///77///++/////8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A//77///++////vv/////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP/++////vv///77/////wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD///8A////AP///wD//vv///77///++/////8A////AP///wD///8A////AP///wD///8A////AA==',
  ),
  'goblin': (
    13,
    10,
    'nszTAJ7M0wCezNMAEj4R/xI+Ef8SPhH/Ej4R/xI+Ef8SPhH/nszTAJ7M0wCezNMAnszTAJ7M0wASPhH/Ej4R/02QJv97rjL/e64y/3uuMv9NkCb/Ej4R/xI+Ef8SPhH/nszTAJ7M0wCezNMAEj4R/02QJv97rjL/e64y/3uuMv97rjL/e64y/3uuMv8ICAj/CAgI/57M0wCezNMAnszTABI+Ef8SPhH/e64y/xI+Ef97rjL/Ej4R/3uuMv97rjL/CAgI/7Obff8ICAj/nszTAJ7M0wCezNMAEj4R/3uuMv97rjL/e64y/3uuMv97rjL/e64y/wgICP+zm33/CAgI/57M0wCezNMAaTs2/2k7Nv8ICAj/CAgI/wgICP8ICAj/CAgI/wgICP9pOzb/s5t9/wgICP+ezNMAaTs2/6lfMv+pXzL/qV8y/wgICP+zm33/s5t9/7Obff9pOzb/qV8y/6lfMv+pXzL/CAgI/2k7Nv+pXzL/qV8y/6lfMv8ICAj/qV8y/6lfMv+pXzL/CAgI/3uuMv97rjL/e64y/wgICP9pOzb/qV8y/6lfMv+pXzL/CAgI/1ekv/9XpL//Ej4R/7Obff8ICAj/qV8y/wgICP+ezNMAnszTAAgICP8ICAj/CAgI/3uuMv9XpL//V6S//xI+Ef8SPhH/CAgI/wgICP8ICAj/nszTAA==',
  ),
  'skeleton': (
    13,
    11,
    'nszTAJ7M0wCezNMATExM/0xMTP9MTEz/TExM/0xMTP9MTEz/nszTAJ7M0wCezNMAnszTAJ7M0wCezNMATExM/////////////////////////////////0xMTP+ezNMAnszTAJ7M0wCezNMAnszTAExMTP//////fUVS////////////fUVS//////8ICAj/CAgI/57M0wCezNMAnszTAJ7M0wBMTEz/////////////////////////////////CAgI/7Obff8ICAj/nszTAJ7M0wCezNMACAgI/31FUv//////fUVS//////99RVL/fUVS/wgICP+zm33/CAgI/57M0wCezNMAl3Vs/5d1bP99RVL/fUVS/31FUv99RVL/TExM/0xMTP8ICAj/s5t9/wgICP+ezNMACAgI/7Obff+zm33/s5t9/31FUv9MTEz/s5t9/7Obff9MTEz/CAgI/7Obff8ICAj/nszTAAgICP+zm33/7OXc/7Obff99RVL/s5t9/7Obff9MTEz/CAgI/31FUv99RVL/fUVS/wgICP8ICAj/s5t9/7Obff+zm33/TExM/0xMTP9MTEz/s5t9/wgICP////////////////8ICAj/nszTAAgICP8ICAj/CAgI/0xMTP9MTEz/TExM/0xMTP+zm33/CAgI/wgICP8ICAj/nszTAAgICP9MTEz/TExM/0xMTP+ezNMAnszTAJ7M0wCezNMATExM/0xMTP9MTEz/CAgI/57M0wA=',
  ),
  'cyclop': (
    32,
    16,
    'nszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMATExM/0xMTP9MTEz/nszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAExMTP9MTEz/TExM/57M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wBMTEz/1tSv/0xMTP+ezNMAMZIv/zGSL/8xki//MZIv/y50PP8udDz/TExM/9bUr/9MTEz/nszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAExMTP/W1K//1tSv/zGSL/9CrDf/Qqw3/0KsN/9CrDf/Qqw3/zGSL//W1K//1tSv/0xMTP+ezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMATExM/9bUr//W1K//Qqw3/0KsN/9CrDf/Qqw3/0KsN/9CrDf/MZIv/9bUr//W1K//TExM/57M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wBMTEz/MZIv/zGSL/9CrDf//////wgICP8ICAj//////0KsN/9CrDf/Qqw3/0KsN/8ICAj/nszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTADGSL/9CrDf/Qqw3/0KsN/9CrDf///////////9CrDf/Qqw3/0KsN/8udDz/Qqw3/wgICP9MTEz/nszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAMZIv/0KsN/9CrDf/LnQ8/y50PP8udDz/LnQ8/0KsN/9CrDf/Qqw3/wgICP8udDz/LnQ8/y50PP8udDz/LnQ8/0xMTP+ezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wCezNMAnszTAJ7M0wBMTEz/CAgI/wgICP8ICAj/Qqw3/y50PP9CrDf/Qqw3/0KsN/9CrDf/LnQ8/0KsN/9CrDf/MZIv/zcgHv8xki//Qqw3/0KsN/9CrDf/CAgI/0xMTP+ezNMAnszTAJ7M0wCezNMAaTs2/2k7Nv+ezNMAnszTAJ7M0wCezNMATExM/wgICP9CrDf/aTs2/2k7Nv8xki//Qqw3/0KsN/9CrDf/Qqw3/0KsN/9CrDf/MZIv/zGSL/+pXzL/LnQ8/0KsN/9CrDf/Qqw3/0KsN/9CrDf/CAgI/0xMTP+ezNMAnszTAJ7M0wBpOzb/1tSv/2k7Nv9pOzb/CAgI/wgICP8ICAj/Qqw3/0KsN/9CrDf/aTs2/2k7Nv8xki//Qqw3/0KsN/9CrDf/MZIv/zGSL/9pOzb/aTs2/6lfMv8udDz/MZIv/0KsN/9CrDf/Qqw3/zGSL/8xki//CAgI/0xMTP+ezNMAaTs2/6lfMv+pXzL/qV8y/9bUr/9pOzb/aTs2/wgICP8ICAj/LnQ8/0KsN/9pOzb/aTs2/2k7Nv8xki//MZIv/zGSL/9pOzb/aTs2/2k7Nv9pOzb/qV8y/y50PP8xki//Qqw3/0KsN/8xki//MZIv/zGSL/8xki//CAgI/57M0wBpOzb/qV8y/6lfMv+pXzL/qV8y/6lfMv+pXzL/aTs2/2k7Nv8udDz/MZIv/zGSL//W1K//1tSv/zcgHv+pXzL/qV8y/6lfMv9pOzb/aTs2/6lfMv+pXzL/LnQ8/zGSL/8xki//MZIv/zGSL/8xki//MZIv/zGSL/8ICAj/aTs2/9bUr/+pXzL/qV8y/6lfMv+pXzL/qV8y/6lfMv9pOzb/aTs2/y50PP8xki//MZIv/9bUr//W1K//NyAe/2k7Nv9pOzb/qV8y/6lfMv+pXzL/qV8y/2k7Nv9pOzb/NyAe/wgICP8ICAj/MZIv/zGSL/8xki//MZIv/wgICP9pOzb/CAgI/6lfMv+pXzL/1tSv/6lfMv9pOzb/aTs2/wgICP8udDz/LnQ8/zGSL/8xki//NyAe/zcgHv9pOzb/aTs2/2k7Nv+pXzL/qV8y/6lfMv+pXzL/aTs2/y50PP8udDz/Qqw3/y50PP8ICAj/MZIv/zGSL/8xki//CAgI/57M0wCezNMACAgI/wgICP/W1K//CAgI/wgICP8ICAj/TExM/y50PP9CrDf/Qqw3/0KsN/8xki//aTs2/2k7Nv9pOzb/aTs2/2k7Nv9pOzb/aTs2/y50PP8udDz/Qqw3/0KsN/9CrDf/Qqw3/y50PP8ICAj/CAgI/wgICP9MTEz/nszTAJ7M0wCezNMATExM/wgICP9MTEz/nszTAJ7M0wAudDz/Qqw3/0KsN/9CrDf/Qqw3/zGSL/8xki//CAgI/wgICP83IB7/NyAe/zcgHv8ICAj/CAgI/wgICP8xki//MZIv/0KsN/9CrDf/Qqw3/0KsN/8ICAj/TExM/57M0wA=',
  ),
  'potion': (
    11,
    11,
    'QIAAAECAAAAcLzb/HC82/xwvNv8cLzb/HC82/xwvNv8cLzb/QIAAAECAAABAgAAAQIAAABwvNv+p0tX/+//r//v/6/+p0tX/V6S//xwvNv9AgAAAQIAAAECAAABAgAAATExM/xwvNv9XpL//QIAAAFekv/8cLzb/TExM/0CAAABAgAAAQIAAAECAAABMTEz/HC82/1ekv/9AgAAAV6S//xwvNv9MTEz/QIAAAECAAABAgAAATExM/xwvNv+p0tX/QIAAAECAAABAgAAAV6S//xwvNv9MTEz/QIAAAECAAAAcLzb/qdLV/0CAAAD7/+v/QIAAAECAAABXpL//V6S//xwvNv9AgAAAQIAAABwvNv+p0tX/6DAw//v/6//oMDD/6DAw/31FUv9XpL//HC82/0CAAABAgAAACAgI/6nS1f/oMDD/6DAw/+gwMP/oMDD/fUVS/1ekv/8ICAj/QIAAAECAAAAICAj/V6S//31FUv99RVL/fUVS/31FUv99RVL/V6S//wgICP9AgAAAQIAAAExMTP8ICAj/V6S//1ekv/9XpL//V6S//1ekv/8ICAj/TExM/0CAAABAgAAAQIAAAExMTP8ICAj/CAgI/wgICP8ICAj/CAgI/0xMTP9AgAAAQIAAAA==',
  ),
  'chest': (
    12,
    9,
    '9apXAH1FUv99RVL/fUVS/31FUv99RVL/fUVS/31FUv99RVL/fUVS/31FUv8Ac6YAfUVS//zegv/83oL//N6C///yzP//8sz///LM///yzP/83oL/+chw/+SMT/99RVL/fUVS//zegv/83oL///LM///yzP//8sz//N6C//zegv/5yHD/+chw/+SMT/99RVL/fUVS//zegv/83oL///LM///yzP//8sz//N6C//zegv/5yHD/+chw/+SMT/99RVL/fUVS//zegv//8sz///LM//zegv/83oL//N6C//nIcP/5yHD/+chw/+SMT/99RVL/fUVS/+SMT//5yHD/+chw/+SMT//kjE//5IxP/+SMT//kjE//5IxP/+SMT/8ICAj/CAgI/31FUv99RVL/fUVS/wgICP8ICAj/CAgI/wgICP99RVL/fUVS/31FUv8ICAj/CAgI/71uVP/kjE//5IxP/71uVP+9blT/vW5U/71uVP+9blT/vW5U/71uVP8ICAj/CAgI/71uVP/kjE//5IxP/71uVP+9blT/vW5U/71uVP+9blT/vW5U/71uVP8ICAj/',
  ),
  'coin': (
    7,
    7,
    'QIAAAExMTP99RVL/fUVS/31FUv9MTEz/QIAAAExMTP99RVL/+//r//rQUf/60FH/fUVS/0xMTP99RVL/+//r//rQUf/xgED/+tBR//rQUf8ICAj/fUVS//rQUf/60FH/8YBA//rQUf/60FH/CAgI/wgICP/60FH/+tBR//GAQP/60FH/+tBR/wgICP9MTEz/CAgI//rQUf/60FH/+tBR/wgICP9MTEz/QIAAAExMTP8ICAj/CAgI/wgICP9MTEz/+tBRAA==',
  ),
};
final _pictures = <String, ui.Picture>{};
ui.Picture _picture(String name) => _pictures.putIfAbsent(name, () {
  final (w, h, encoded) = _raw[name]!;
  final rgba = base64Decode(encoded);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = Paint()..isAntiAlias = false;
  for (var y = 0; y < h; y++) {
    var x = 0;
    while (x < w) {
      final i = (y * w + x) * 4;
      var end = x + 1;
      while (end < w) {
        final j = (y * w + end) * 4;
        if (rgba[i] != rgba[j] ||
            rgba[i + 1] != rgba[j + 1] ||
            rgba[i + 2] != rgba[j + 2] ||
            rgba[i + 3] != rgba[j + 3]) {
          break;
        }
        end++;
      }
      if (rgba[i + 3] > 0) {
        paint.color = Color.fromARGB(
          rgba[i + 3],
          rgba[i],
          rgba[i + 1],
          rgba[i + 2],
        );
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), (end - x).toDouble(), 1),
          paint,
        );
      }
      x = end;
    }
  }
  return recorder.endRecording();
});
void paintAdventureSprite(
  Canvas canvas,
  String name,
  Rect bounds, {
  required Color fallback,
  bool flip = false,
}) {
  final raw = _raw[name];
  if (raw == null) {
    canvas.drawRect(bounds, Paint()..color = fallback);
    return;
  }
  final (w, h, _) = raw;
  final factor = bounds.width / w < bounds.height / h
      ? bounds.width / w
      : bounds.height / h;
  canvas.save();
  canvas.translate(bounds.center.dx, bounds.center.dy);
  canvas.scale(flip ? -factor : factor, factor);
  canvas.translate(-w / 2, -h / 2);
  canvas.drawPicture(_picture(name));
  canvas.restore();
}
