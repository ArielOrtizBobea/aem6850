// Evapotranspiration on Las Vegas golf courses, by course and month.
// Runs in the Earth Engine Code Editor (code.earthengine.google.com): paste it and press Run.

// The 39 course outlines, a table anyone can read
var courses = ee.FeatureCollection('projects/landsat-et-extraction/assets/lv_golf_courses');

// OpenET monthly evapotranspiration: keep seven years, the images over the courses, one band
var et = ee.ImageCollection('projects/openet/assets/ensemble/conus/gridmet/monthly/v2_1')
  .filterDate('2019-01-01', '2026-01-01')
  .filterBounds(courses)
  .select('et_ensemble_mad');                      // mm of water in the month
print('Images', et.size());                        // 84, one per month

// Draw July 2024 and the outlines on the map
var july = et.filterDate('2024-07-01', '2024-08-01').first();
var colours = {min: 0, max: 160, palette: ['f5efe0', 'c9d79b', '3f9f67', '0b5c5a']};
Map.centerObject(courses, 11);
Map.addLayer(july, colours, 'Water in July 2024 (mm)');
Map.addLayer(courses.style({color: 'black', fillColor: '00000000'}), {}, 'Golf courses');

// For each month, the mean of the 30 m cells inside each outline
var table = et.map(function(image) {
  return image.reduceRegions({
    collection: courses,
    reducer: ee.Reducer.mean().setOutputs(['et_mm']),
    scale: 30
  }).map(function(course) {
    return course.set('month', image.date().format('YYYY-MM'));
  });
}).flatten();
print('First rows', table.limit(3));

// Write the table to Google Drive: start the task in the Tasks tab
Export.table.toDrive({
  collection: table,
  description: 'golf_et_monthly',
  fileFormat: 'CSV',
  selectors: ['course_id', 'name', 'status', 'acres', 'month', 'et_mm']
});
