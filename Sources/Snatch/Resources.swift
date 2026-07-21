import Foundation

/// Resource bundle for bundled images. `Bundle.module` embeds a build-time absolute path as
/// a search candidate (triggering Documents-folder TCC prompts after distribution), so we
/// locate the SPM resource bundle sitting next to the running app instead.
let resourceBundle: Bundle = {
    if let url = Bundle.main.url(forResource: "Snatch_Snatch", withExtension: "bundle"),
       let bundle = Bundle(url: url) {
        return bundle
    }
    return .main
}()
