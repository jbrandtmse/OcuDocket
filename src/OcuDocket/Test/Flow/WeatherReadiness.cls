/// A test double, not a test: OcuDocket.Flow.Weather with its ready state taken from ^||OcuDocketWeatherReady (1 ready, otherwise
/// not ready) instead of the saved copy's ready marker, so that a test can ask DueNow about both states.
Class OcuDocket.Test.Flow.WeatherReadiness Extends OcuDocket.Flow.Weather
{

ClassMethod Ready() As %Boolean
{
    Quit +$Get(^||OcuDocketWeatherReady)
}

}
