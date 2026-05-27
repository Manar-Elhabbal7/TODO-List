import 'package:flutter/material.dart';
import 'dart:developer';

class SizeConfig {
  static late MediaQueryData _mediaQueryData;
  static late double screenWidth, screenHeight;
  static late Orientation orientation;

  static void init(BuildContext context) {
    _mediaQueryData = MediaQuery.of(context);
    screenWidth = _mediaQueryData.size.width;
    screenHeight = _mediaQueryData.size.height;
    orientation = _mediaQueryData.orientation;

    log('screenWidth: $screenWidth');
    log('screenHeight: $screenHeight');
  }
}

double getProportionateScreenHeight(double inputHeight) {
  return (inputHeight / 812.0) * SizeConfig.screenHeight;
}

double getProportionateScreenWidth(double inputWidth) {
  return (inputWidth / 375.0) * SizeConfig.screenWidth;
}
