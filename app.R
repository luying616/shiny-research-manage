# ==================== 科研项目管理系统主程序 ====================
# 系统名称：Research Project Management System
# 版本：1.1.0
# 创建时间：2026-01-15
#
# 功能说明：
# - 基于R Shiny的科研项目管理系统
# - 全屏登录界面（样式与 manuscripts app 一致）
# - 支持项目CRUD操作、数据筛选、统计分析、报告生成
# - 使用PostgreSQL数据库
# - 模块化设计，便于维护和扩展
# ==============================================================

# ==================== 加载全局配置 ====================
source("global.R")

# ==================== 加载模块 ====================
source("modules/auth_module.R")

# 登录记忆（cookie 自动登录，30 天）：共用助手；文件缺失时降级为「没有自动登录」
if (file.exists("/data/share/luying/shinyApp_shared/auth_memory.R")) {
  source("/data/share/luying/shinyApp_shared/auth_memory.R")
}
source("modules/project_code_generator.R")
source("modules/dashboard_module.R")
source("modules/project_module.R")
source("modules/reports_module.R")
source("modules/attachment_module.R")

log_info("所有模块加载完成")

# ==================== 用户界面 (UI) ====================
ui <- dashboardPage(
  skin = "purple",

  # ==================== 头部 ====================
  dashboardHeader(
    # shinydashboard 会把该纯文本同时写入浏览器 HTML <title>；不要放 div/img
    title = APP_NAME,
    titleWidth = 350,

    # 当前登录用户
    tags$li(
      class = "dropdown user-info",
      id = "user-info",
      div(
        class = "user-avatar-small",
        uiOutput("user_initials", inline = TRUE),
        title = uiOutput("user_tooltip", inline = TRUE)
      )
    ),
    # 退出登录
    tags$li(
      class = "dropdown",
      id = "logout-btn",
      actionLink(
        "btn_logout",
        "退出",
        icon = icon("sign-out-alt"),
        style = "padding: 5px 8px; font-size: 11px; margin-left: 5px;"
      )
    )
  ),

  # ==================== 侧边栏 ====================
  dashboardSidebar(
    width = 250,
    sidebarMenu(
      id = "sidebar_menu",
      menuItem(
        text = "仪表板",
        tabName = "dashboard",
        icon = icon("tachometer-alt")
      ),
      menuItem(
        text = "项目管理",
        tabName = "projects",
        icon = icon("folder-open")
      ),
      menuItem(
        text = "报告生成",
        tabName = "reports",
        icon = icon("file-alt")
      ),
      menuItem(
        text = "系统帮助",
        tabName = "help",
        icon = icon("question-circle")
      ),

      # 分隔线
      br(),
      hr(),

      # 系统信息
      div(
        style = "padding: 15px; color: #999; font-size: 12px;",
        p(sprintf("版本: %s", APP_VERSION)),
        # 用户名跟着登录态变（原来写死「未登录」，手动登录时也不更新）
        uiOutput("sys_user_line"),
        if (DEBUG_MODE) {
          p(
            style = "color: #f39c12;",
            icon("exclamation-triangle"),
            " 调试模式"
          )
        }
      )
    )
  ),

  # ==================== 主体内容 ====================
  dashboardBody(
    # 加载自定义CSS
    tags$head(
      tags$title("科研项目管理系统"),
      # 登录记忆: 写/清 cookie + 页面加载时把令牌交给服务端自动登录
      if (exists("am_js")) am_js("ProjectHub") else NULL,
      tags$link(rel = "stylesheet", type = "text/css", href = "style.css?v=20261216b"),
      # 浏览器标签页图标
      if (file.exists("www/logo_tab.png")) {
        tags$link(rel = "icon", type = "image/png", href = "logo_tab.png")
      },
      # 添加响应式CSS
      tags$style(HTML("
    @media (max-width: 768px) {
      .logo-title-container img {
        height: 30px !important;
        margin-right: 10px !important;
      }
      .logo-title-container span {
        font-size: 16px !important;
      }
    }
  ")),
      tags$script(HTML("
    // 仪表板跳转函数兜底定义（页面级脚本，先于模块脚本执行）
    if (typeof window.projectHubJump === 'undefined') {
      window.projectHubJump = function(payload) {
        Shiny.setInputValue('dash_jump', payload, {priority: 'event'});
      };
    }

    // 全局项目操作按钮处理函数
    function handleViewProject(projectId) {
      Shiny.setInputValue('view_project', projectId, {priority: 'event'});
    }

    function handleEditProject(projectId) {
      Shiny.setInputValue('edit_project', projectId, {priority: 'event'});
    }

    function handleManageAttachments(projectId) {
      Shiny.setInputValue('manage_attachments', projectId, {priority: 'event'});
    }

    function handleDeleteProject(projectId) {
      Shiny.setInputValue('delete_project', projectId, {priority: 'event'});
    }

    // 文档管理相关函数
    function previewDocument(documentId) {
      Shiny.setInputValue('preview_document', documentId, {priority: 'event'});
    }

    function downloadDocument(documentId) {
      Shiny.setInputValue('download_document', documentId, {priority: 'event'});
    }

    function deleteDocument(documentId) {
      if (confirm('确定要删除这个文档吗？此操作不可撤销。')) {
        Shiny.setInputValue('delete_document', documentId, {priority: 'event'});
      }
    }

    // 项目表格按钮点击处理
    $(document).ready(function() {
      // 仪表板统计卡片点击（事件委托：点卡片里的数字/文字也能跳清单）
      $(document).on('click', '.dash-clickable', function() {
        var payload = $(this).attr('data-jump');
        if (payload) {
          Shiny.setInputValue('dash_jump', payload, {priority: 'event'});
        }
      });

      // 使用事件委托处理动态生成的按钮
      $(document).on('click', '.project-view-btn', function() {
        var projectId = $(this).data('project-id');
        if (projectId) {
          Shiny.setInputValue('view_project', projectId, {priority: 'event'});
        }
      });

      $(document).on('click', '.project-edit-btn', function() {
        var projectId = $(this).data('project-id');
        if (projectId) {
          Shiny.setInputValue('edit_project', projectId, {priority: 'event'});
        }
      });

      $(document).on('click', '.project-attach-btn', function() {
        var projectId = $(this).data('project-id');
        if (projectId) {
          Shiny.setInputValue('manage_attachments', projectId, {priority: 'event'});
        }
      });

      $(document).on('click', '.project-delete-btn', function() {
        var projectId = $(this).data('project-id');
        if (projectId) {
          Shiny.setInputValue('delete_project', projectId, {priority: 'event'});
        }
      });

      // 文件上传区域美化
      $('.shiny-file-input').on('dragover', function(e) {
        e.preventDefault();
        $(this).css('border-color', '#3498db');
      });

      $('.shiny-file-input').on('dragleave', function(e) {
        e.preventDefault();
        $(this).css('border-color', '#ccc');
      });

      $('.shiny-file-input').on('drop', function(e) {
        e.preventDefault();
        $(this).css('border-color', '#2ecc71');
      });
    });
  ")),
      tags$script(HTML("
    // 文件拖放功能
    $(document).ready(function() {
      // 为所有上传区域添加拖放支持
      function initDropZone(dropZoneId, fileInputId) {
        var dropZone = $('#' + dropZoneId);
        var fileInput = $('#' + fileInputId);

        if (dropZone.length && fileInput.length) {
          dropZone.on('dragover', function(e) {
            e.preventDefault();
            e.stopPropagation();
            $(this).addClass('dragover');
          });

          dropZone.on('dragleave', function(e) {
            e.preventDefault();
            e.stopPropagation();
            $(this).removeClass('dragover');
          });

          dropZone.on('drop', function(e) {
            e.preventDefault();
            e.stopPropagation();
            $(this).removeClass('dragover');

            var files = e.originalEvent.dataTransfer.files;
            if (files.length > 0) {
              // 触发文件输入
              fileInput[0].files = files;
              fileInput.trigger('change');
            }
          });

          // 点击区域触发文件选择
          dropZone.on('click', function(e) {
            if (e.target.tagName !== 'INPUT' && e.target.tagName !== 'BUTTON') {
              fileInput.trigger('click');
            }
          });
        }
      }

      // 初始化所有上传区域
      initDropZone('drop_zone', 'quick_file_input');

      // 监听Shiny页面变化，重新初始化
      $(document).on('shiny:connected', function() {
        setTimeout(function() {
          initDropZone('drop_zone', 'quick_file_input');
        }, 500);
      });
    });
  "))
    ),

    # ==================== 登录界面 ====================
    useShinyjs(),

    # 认证模块（登录前显示）
    uiOutput("auth_ui"),

    # ==================== 标签页内容（登录后显示）====================
    hidden(
      div(
        id = "main_content",
        tabItems(
          # ==================== 仪表板页面 ====================
          tabItem(
            tabName = "dashboard",
            h2(class = "page-title", "项目统计仪表板"),
            dashboard_ui("dashboard_module")
          ),

          # ==================== 项目管理页面 ====================
          tabItem(
            tabName = "projects",
            h2(class = "page-title", "项目管理"),
            project_module_ui("project_module")
          ),

          # ==================== 报告生成页面 ====================
          tabItem(
            tabName = "reports",
            h2(class = "page-title", "报告生成"),
            reports_ui("reports_module")
          ),

          # ==================== 系统帮助页面 ====================
          tabItem(
            tabName = "help",
            h2(class = "page-title", "系统帮助"),
            fluidRow(
              column(
                width = 12,
                div(
                  class = "box",
                  div(
                    class = "box-header",
                    h3(class = "box-title", tagList(icon("book"), "使用指南"))
                  ),
                  div(
                    class = "box-body",
                    # 读取README.md文件
                    if (file.exists("README.md")) {
                      tryCatch({
                        includeMarkdown("README.md")
                      }, error = function(e) {
                        div(
                          class = "alert alert-warning",
                          icon("exclamation-triangle"),
                          " 无法加载帮助文档"
                        )
                      })
                    } else {
                      div(
                        class = "alert alert-info",
                        h4("欢迎使用科研项目管理系统"),
                        p("这是一个基于R Shiny的科研项目管理系统，用于管理三甲医院科研实验室的各类科研项目。"),

                        h4("主要功能："),
                        tags$ul(
                          tags$li("项目管理：创建、编辑、查看、删除科研项目"),
                          tags$li("智能编号：自动生成项目编号"),
                          tags$li("数据筛选：多条件组合筛选项目"),
                          tags$li("统计展示：仪表板显示项目统计信息"),
                          tags$li("数据导出：支持CSV和Excel格式导出"),
                          tags$li("报告生成：生成各类项目分析报告")
                        ),

                        h4("快速开始："),
                        tags$ol(
                          tags$li('点击左侧"仪表板"查看项目总览'),
                          tags$li('点击"项目管理"创建或管理项目'),
                          tags$li("使用筛选功能快速查找项目"),
                          tags$li('在"报告生成"页面生成分析报告')
                        ),

                        h4("技术支持："),
                        p("如有问题，请联系系统管理员。")
                      )
                    }
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

# ==================== 服务器逻辑 (Server) ====================
server <- function(input, output, session) {

  log_info("应用服务器启动")

  # ==================== 认证模块 ====================
  output$auth_ui <- renderUI({
    auth_module_ui("auth")
  })

  auth <- auth_module_server("auth", db_pool = db_pool)

  # ---- 登录记忆: cookie 里的令牌自动登录 (刷新不用再输密码) ----
  observeEvent(input$am_token, {
    usr <- am_verify("ProjectHub", input$am_token, pool = db_pool)
    if (!is.null(usr)) {
      ok <- tryCatch(auth$login_by_username(usr), error = function(e) {
        log_error(sprintf("自动登录出错: %s", e$message)); FALSE
      })
      if (isTRUE(ok)) log_info(sprintf("自动登录成功: %s", usr))
    }
  }, ignoreInit = TRUE)

  user_state <- reactiveValues(
    is_authenticated = FALSE,
    user_data = NULL
  )

  # 认证状态 -> 登录层/主内容 显隐
  observe({
    if (DEBUG_MODE) {
      ok <- TRUE
      ud <- list(user_id = 1, username = "admin", role = "admin",
                 email = "admin@example.com", department = "调试模式")
    } else {
      ok <- isTRUE(auth$is_authenticated())
      ud <- if (ok) auth$user_info() else NULL
    }

    user_state$is_authenticated <- ok
    user_state$user_data <- ud

    if (ok) {
      shinyjs::hide("auth_ui")
      shinyjs::show("main_content")
    } else {
      shinyjs::show("auth_ui")
      shinyjs::hide("main_content")
    }
  })

  # 顶部用户信息
  observe({
    req(user_state$is_authenticated)
    ud <- user_state$user_data

    output$sys_user_line <- renderUI({
      nm <- if (!is.null(ud) && !is.null(ud$username) && nzchar(ud$username)) {
        ud$username
      } else if (DEBUG_MODE) "调试模式" else "未登录"
      p(sprintf("用户: %s", nm))
    })

    output$user_initials <- renderText({
      if (is.null(ud) || is.null(ud$username) || !nzchar(ud$username)) "?" else substr(ud$username, 1, 1)
    })

    output$user_tooltip <- renderText({
      if (is.null(ud) || is.null(ud$username)) {
        "未登录"
      } else if (is.null(ud$role) || !nzchar(ud$role)) {
        ud$username
      } else {
        paste(ud$username, "-", ud$role)
      }
    })

    log_info(sprintf("界面已更新，当前用户: %s",
                     if (is.null(ud) || is.null(ud$username)) "未知" else ud$username))
  })

  # 退出登录
  observeEvent(input$btn_logout, {
    log_info("用户请求退出登录")
    if (!DEBUG_MODE) {
      auth$logout()
    }
    user_state$is_authenticated <- FALSE
    user_state$user_data <- NULL
    shinyjs::show("auth_ui")
    shinyjs::hide("main_content")
    showNotification("已退出登录", type = "info")
  })

  # ==================== 跨模块跳转（仪表板 -> 项目清单）====================
  nav_target <- reactiveVal(NULL)     # 侧边栏目标 tab
  jump_request <- reactiveVal(NULL)   # 清单筛选 / 打开详情请求

  # 当前登录用户上下文（可见性过滤：私人清单项目仅本人可见）
  user_ctx <- reactiveVal(list(user_id = NULL, role = NULL, logged_in = FALSE))
  # 调试模式下用哪个账号看清单（默认 PI = 2；改成 1 可模拟"别人登录"）
  debug_user_id <- suppressWarnings(as.integer(Sys.getenv("PROJECTHUB_DEBUG_USER", "2")))

  observe({
    ud <- user_state$user_data
    if (DEBUG_MODE) {
      # 调试模式按指定账号看（可看到全部清单）
      user_ctx(list(user_id = if (is.na(debug_user_id)) 2L else debug_user_id,
                    role = "admin", logged_in = TRUE))
    } else if (!is.null(ud) && !is.null(ud$user_id)) {
      user_ctx(list(user_id = as.integer(ud$user_id), role = ud$role, logged_in = TRUE))
    } else {
      user_ctx(list(user_id = NULL, role = NULL, logged_in = FALSE))
    }
  })

  # 仪表板模块
  dashboard_server("dashboard_module", db_pool = db_pool, user_ctx = user_ctx)

  # 项目管理模块
  project_module_server("project_module", db_pool = db_pool,
                        jump_request = jump_request, user_ctx = user_ctx)

  # 仪表板点击 -> 跳转项目管理
  last_jump <- reactiveVal(NULL)
  observeEvent(input$dash_jump, {
    payload <- input$dash_jump
    if (is.null(payload) || !nzchar(payload)) {
      return()
    }
    # 同一 payload 在 1 秒内重复触发只处理一次（inline onclick + 事件委托 双保险去重）
    prev <- last_jump()
    if (!is.null(prev) && identical(prev$payload, payload) &&
        as.numeric(difftime(Sys.time(), prev$ts, units = "secs")) < 1) {
      return()
    }
    last_jump(list(payload = payload, ts = Sys.time()))

    parts <- strsplit(payload, "|", fixed = TRUE)[[1]]
    kind <- parts[1]
    value <- if (length(parts) > 1) parts[2] else ""

    log_info(sprintf("仪表板跳转请求: kind=%s value=%s", kind, value))

    nav_target("projects")
    jump_request(list(kind = kind, value = value, ts = Sys.time()))

    # 兜底切页：直接点击侧边栏页签（比 updateTabItems 可靠，避免竞态），并回到页面顶部
    shinyjs::delay(60, {
      shinyjs::runjs("
        (function() {
          var link = document.querySelector('a[data-value=\"projects\"]');
          if (link) { link.click(); }
          window.scrollTo(0, 0);
        })();
      ")
    })
  })

  # 切换侧边栏 tab
  observeEvent(nav_target(), {
    t <- nav_target()
    if (!is.null(t) && nzchar(t)) {
      updateTabItems(session, "sidebar_menu", selected = t)
    }
  }, ignoreNULL = TRUE)

  # ==================== 报告模块 ====================
  reports_server("reports_module", db_pool = db_pool)

  # ==================== 会话结束处理 ====================
  session$onSessionEnded(function() {
    log_info("用户会话结束")
  })

  # ==================== 错误处理 ====================
  options(shiny.error = function() {
    log_error("应用发生错误")
  })

  log_info("服务器初始化完成")
}

# ==================== 运行应用 ====================
shinyApp(ui = ui, server = server)
