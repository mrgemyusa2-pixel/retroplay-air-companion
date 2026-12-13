package {
    import flash.display.Loader;
    import flash.display.Sprite;
    import flash.display.StageAlign;
    import flash.display.StageScaleMode;
    import flash.events.ErrorEvent;
    import flash.events.Event;
    import flash.events.IOErrorEvent;
    import flash.events.MouseEvent;
    import flash.events.SecurityErrorEvent;
    import flash.events.UncaughtErrorEvent;
    import flash.geom.Rectangle;
    import flash.media.StageWebView;
    import flash.net.URLRequest;
    import flash.system.ApplicationDomain;
    import flash.system.LoaderContext;
    import flash.text.TextField;
    import flash.text.TextFieldType;
    import flash.text.TextFormat;

    public class Main extends Sprite {

        private var urlInput:TextField;
        private var statusText:TextField;
        private var webView:StageWebView;
        private var swfLoader:Loader;
        private var topBarHeight:int = 72;

        public function Main() {
            stage.scaleMode = StageScaleMode.NO_SCALE;
            stage.align = StageAlign.TOP_LEFT;

            loaderInfo.uncaughtErrorEvents.addEventListener(
                UncaughtErrorEvent.UNCAUGHT_ERROR,
                onUncaughtError
            );

            buildUi();
            stage.addEventListener(Event.RESIZE, onStageResize);
        }

        private function buildUi():void {
            var bg:Sprite = new Sprite();
            bg.graphics.beginFill(0x0B0E14);
            bg.graphics.drawRect(0, 0, stage.stageWidth, stage.stageHeight);
            bg.graphics.endFill();
            addChild(bg);

            var tfFormat:TextFormat = new TextFormat("_sans", 22, 0xF3F6FA);
            urlInput = new TextField();
            urlInput.type = TextFieldType.INPUT;
            urlInput.defaultTextFormat = tfFormat;
            urlInput.background = true;
            urlInput.backgroundColor = 0x1E2636;
            urlInput.border = true;
            urlInput.borderColor = 0x00E5FF;
            urlInput.text = "https://wartune.wan.com";
            urlInput.x = 12;
            urlInput.y = 12;
            urlInput.height = 48;
            urlInput.width = Math.max(200, stage.stageWidth - 360);
            addChild(urlInput);

            var btnWeb:Sprite = createButton("تصفح", 0x00E5FF, 0x0B0E14);
            btnWeb.x = urlInput.x + urlInput.width + 10;
            btnWeb.y = 12;
            btnWeb.addEventListener(MouseEvent.CLICK, function(e:MouseEvent):void {
                openInStageWebView(urlInput.text);
            });
            addChild(btnWeb);

            var btnSwf:Sprite = createButton("تشغيل SWF", 0x7C4DFF, 0xFFFFFF);
            btnSwf.x = btnWeb.x + 115;
            btnSwf.y = 12;
            btnSwf.addEventListener(MouseEvent.CLICK, function(e:MouseEvent):void {
                loadExternalSwf(urlInput.text);
            });
            addChild(btnSwf);

            var btnCloseWeb:Sprite = createButton("إخفاء الويب", 0x283244, 0xF3F6FA);
            btnCloseWeb.x = btnSwf.x + 135;
            btnCloseWeb.y = 12;
            btnCloseWeb.addEventListener(MouseEvent.CLICK, function(e:MouseEvent):void {
                hideWebView();
            });
            addChild(btnCloseWeb);

            statusText = new TextField();
            statusText.defaultTextFormat = new TextFormat("_sans", 18, 0x00E5FF);
            statusText.x = 12;
            statusText.y = topBarHeight;
            statusText.width = stage.stageWidth - 24;
            statusText.height = 36;
            statusText.text = "أدخل رابط الموقع للتصفح أو رابط ملف .swf مباشر للتشغيل عبر AIR";
            addChild(statusText);
        }

        private function createButton(label:String, bgColor:uint, textColor:uint):Sprite {
            var btn:Sprite = new Sprite();
            btn.graphics.beginFill(bgColor);
            btn.graphics.drawRoundRect(0, 0, 105, 48, 10, 10);
            btn.graphics.endFill();

            var tf:TextField = new TextField();
            tf.defaultTextFormat = new TextFormat("_sans", 18, textColor, true);
            tf.text = label;
            tf.selectable = false;
            tf.mouseEnabled = false;
            tf.width = 105;
            tf.height = 32;
            tf.y = 10;
            tf.x = 8;
            btn.addChild(tf);
            return btn;
        }

        private function openInStageWebView(url:String):void {
            hideSwfLoader();
            if (!webView) {
                webView = new StageWebView(true);
                webView.stage = stage;
                webView.addEventListener(Event.COMPLETE, function(e:Event):void {
                    urlInput.text = webView.location;
                    statusText.text = "تم التحميل: " + webView.location;
                });
            }
            webView.viewPort = new Rectangle(
                0,
                topBarHeight + 40,
                stage.stageWidth,
                stage.stageHeight - (topBarHeight + 40)
            );
            webView.loadURL(url);
            statusText.text = "جاري فتح الصفحة...";
        }

        private function hideWebView():void {
            if (webView) {
                webView.stage = null;
                webView.dispose();
                webView = null;
            }
        }

        private function hideSwfLoader():void {
            if (swfLoader) {
                swfLoader.unloadAndStop(true);
                if (swfLoader.parent) removeChild(swfLoader);
                swfLoader = null;
            }
        }

        private function loadExternalSwf(swfUrl:String):void {
            hideWebView();
            hideSwfLoader();

            statusText.text = "جاري تحميل SWF عبر محرك AIR: " + swfUrl;
            swfLoader = new Loader();
            swfLoader.y = topBarHeight + 40;

            swfLoader.contentLoaderInfo.addEventListener(Event.COMPLETE, function(e:Event):void {
                statusText.text = "تم تشغيل ملف SWF بنجاح على محرك AIR!";
            });
            swfLoader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, function(e:IOErrorEvent):void {
                statusText.text = "خطأ تحميل SWF: " + e.text;
            });
            swfLoader.contentLoaderInfo.addEventListener(SecurityErrorEvent.SECURITY_ERROR, function(e:SecurityErrorEvent):void {
                statusText.text = "خطأ أمان SWF: " + e.text;
            });

            addChild(swfLoader);
            var ctx:LoaderContext = new LoaderContext(false, ApplicationDomain.currentDomain);
            swfLoader.load(new URLRequest(swfUrl), ctx);
        }

        private function onStageResize(e:Event):void {
            if (webView) {
                webView.viewPort = new Rectangle(
                    0,
                    topBarHeight + 40,
                    stage.stageWidth,
                    stage.stageHeight - (topBarHeight + 40)
                );
            }
        }

        private function onUncaughtError(e:UncaughtErrorEvent):void {
            var msg:String = e.error is Error ? Error(e.error).message : String(e.error);
            if (e.error is ErrorEvent) msg = ErrorEvent(e.error).text;
            statusText.text = "خطأ AS3: " + msg;
        }
    }
}
