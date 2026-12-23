# ==================== 认证模块 ====================
# 功能：全屏登录界面（样式与 manuscripts app 保持一致）
# 文件：modules/auth_module.R
# 说明：
#   - 登录成功后由 app.R 隐藏登录层、显示主界面
#   - 口令校验兼容两种 sha256 写法（digest 默认 serialize=TRUE 与 serialize=FALSE）
# ===================================================

# 认证模块 UI ====================
auth_module_ui <- function(id) {
  ns <- NS(id)

  tagList(
    useShinyjs(),

    # 自定义CSS
    tags$head(
      tags$style(HTML("
        .login-card { animation: fadeIn 0.5s ease-out; }
        @keyframes fadeIn {
          from { opacity: 0; transform: translateY(-20px); }
          to   { opacity: 1; transform: translateY(0); }
        }
        .shake-animation { animation: shake 0.5s ease-in-out; }
        @keyframes shake {
          0%, 100% { transform: translateX(0); }
          25%      { transform: translateX(-10px); }
          75%      { transform: translateX(10px); }
        }
        .login-footer {
          border-top: 1px solid #eee;
          padding-top: 15px;
          margin-top: 20px;
        }
        .btn-login {
          background: linear-gradient(135deg, #667eea 0%, #764ba2 100%) !important;
          border: none !important;
          transition: all 0.3s ease !important;
        }
        .btn-login:hover {
          transform: translateY(-2px);
          box-shadow: 0 7px 14px rgba(0,0,0,0.1) !important;
        }
        .btn-login:active { transform: translateY(0); }
        .custom-alert {
          border-radius: 8px;
          padding: 12px 15px;
          margin-bottom: 15px;
          font-size: 14px;
          display: flex;
          align-items: center;
        }
        .alert-danger  { background-color: #f8d7da; border: 1px solid #f5c6cb; color: #721c24; }
        .alert-warning { background-color: #fff3cd; border: 1px solid #ffeaa7; color: #856404; }
        .alert-success { background-color: #d4edda; border: 1px solid #c3e6cb; color: #155724; }
        .close-btn {
          background: none; border: none; font-size: 20px;
          color: inherit; opacity: 0.7; cursor: pointer; margin-left: auto;
        }
        .close-btn:hover { opacity: 1; }

        /* 登录输入框对齐：Bootstrap 3 无 input-group-text 等类，这里强制 flex 布局 */
        .login-card .input-group {
          display: flex;
          flex-wrap: nowrap;
          align-items: stretch;
          width: 100%;
        }
        .login-card .input-group .shiny-input-container {
          flex: 1 1 auto;
          width: auto !important;
          margin-bottom: 0;
          display: flex;
          align-items: stretch;
        }
        /* 隐藏 Shiny textInput(label=NULL) 生成的空 label（否则被 .form-group label 命中撑高错位） */
        .login-card .input-group .shiny-input-container .shiny-label-null {
          display: none !important;
        }
        .login-card .input-group .shiny-input-container .form-control {
          flex: 1 1 auto;
          width: 100%;
          height: auto;
          border: 0;
          border-radius: 0;
          box-shadow: none;
        }
        .login-card .input-group .input-group-text {
          display: flex;
          align-items: center;
          justify-content: center;
          flex: 0 0 44px;
          width: 44px;
          background: #fff;
          border: 0;
          border-right: 1px solid #eee !important;
        }
      "))
    ),

    div(
      id = ns("login_container"),
      style = "position: fixed; top: 0; left: 0; width: 100%; height: 100%;
               background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
               z-index: 9999; display: flex; align-items: center;
               justify-content: center; font-family: 'Segoe UI', Arial, sans-serif;",

      div(
        class = "login-card",
        style = "width: 420px; padding: 40px; background: rgba(255, 255, 255, 0.95);
                 border-radius: 15px; box-shadow: 0 15px 35px rgba(0,0,0,0.2);
                 backdrop-filter: blur(10px);",

        # Logo和标题
        div(
          class = "text-center mb-4",
          div(
            style = "width: 80px; height: 80px; margin: 0 auto 20px;
                     background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                     border-radius: 50%; display: flex; align-items: center;
                     justify-content: center;",
            icon("folder-open", class = "fa-2x", style = "color: white;")
          ),
          h2("科研项目管理系统", style = "color: #333; margin-bottom: 8px; font-weight: 600;"),
          p("用户认证登录", style = "color: #666; font-size: 14px; margin-bottom: 30px;")
        ),

        # 登录表单
        div(
          id = ns("login_form"),

          # 错误消息容器
          div(
            id = ns("login_error_container"),
            style = "display: none;",
            class = "custom-alert alert-danger",
            icon("exclamation-circle", style = "margin-right: 10px;"),
            span(id = ns("error_message")),
            tags$button(
              id = ns("close_error"),
              class = "close-btn",
              HTML("&times;")
            )
          ),

          # 用户名输入
          div(
            id = ns("username_container"),
            class = "form-group mb-4",
            tags$label(class = "form-label", style = "font-weight: 500; margin-bottom: 8px;",
                       `for` = ns("username"), "用户名"),
            div(
              class = "input-group",
              style = "border: 1px solid #ddd; border-radius: 8px; overflow: hidden;",
              span(class = "input-group-text", icon("user", style = "color: #666;")),
              textInput(ns("username"), label = NULL, placeholder = "请输入用户名", width = "100%")
            ),
            div(
              id = ns("username_error"),
              class = "invalid-feedback",
              style = "display: none; font-size: 12px; color: #dc3545; margin-top: 5px;"
            )
          ),

          # 密码输入
          div(
            id = ns("password_container"),
            class = "form-group mb-4",
            tags$label(class = "form-label", style = "font-weight: 500; margin-bottom: 8px;",
                       `for` = ns("password"), "密码"),
            div(
              class = "input-group",
              style = "border: 1px solid #ddd; border-radius: 8px; overflow: hidden;",
              span(class = "input-group-text", icon("lock", style = "color: #666;")),
              passwordInput(ns("password"), label = NULL, placeholder = "请输入密码", width = "100%")
            ),
            div(
              id = ns("password_error"),
              class = "invalid-feedback",
              style = "display: none; font-size: 12px; color: #dc3545; margin-top: 5px;"
            )
          ),

          # 记住我选项
          div(
            class = "form-check mb-4",
            style = "font-size: 14px;",
            checkboxInput(
              ns("remember_me"),
              label = "记住我（7天内自动登录）",
              value = FALSE
            ) %>% tagAppendAttributes(class = "form-check-input"),
            tags$label(
              `for` = ns("remember_me"),
              class = "form-check-label",
              style = "color: #666; margin-left: 5px;"
            )
          ),

          # 登录按钮
          div(
            class = "d-grid gap-2 mb-3",
            actionButton(
              ns("login_btn"),
              span(icon("sign-in-alt"), "登录"),
              class = "btn-primary btn-login",
              style = "height: 50px; font-size: 16px; font-weight: 500;",
              width = "100%"
            )
          ),

          # 忘记密码链接
          div(
            class = "text-center mt-3 mb-3",
            tags$a(
              id = ns("forgot_password"),
              href = "#",
              onclick = "return false;",
              "忘记密码？",
              style = "font-size: 14px; color: #667eea; text-decoration: none; cursor: pointer;"
            )
          )
        ),

        # 页脚信息
        div(
          class = "login-footer text-center",
          style = "font-size: 12px; color: #888;",
          p(sprintf("系统版本: v%s", APP_VERSION), style = "margin-bottom: 5px;"),
          p("技术支持: 系统管理员", style = "margin-bottom: 5px;"),
          hr(style = "margin: 10px 0; border-color: #eee;"),
          p("© 2026 科研项目管理系统",
            style = "margin-bottom: 0; font-size: 11px;")
        )
      )
    )
  )
}

# 认证模块 Server ====================
auth_module_server <- function(id, db_pool = NULL) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns

    auth_state <- reactiveValues(
      is_authenticated = FALSE,
      user_info = NULL,
      login_attempts = 0,
      last_attempt_time = Sys.time()
    )

    # 关闭错误消息
    observeEvent(input$close_error, {
      shinyjs::hide("login_error_container")
    })

    # 输入校验
    validate_input <- function(username, password) {
      errors <- list()

      if (is.null(username) || trimws(username) == "") {
        errors$username <- "请输入用户名"
      } else if (nchar(trimws(username)) < 3) {
        errors$username <- "用户名至少3个字符"
      } else if (nchar(trimws(username)) > 50) {
        errors$username <- "用户名不能超过50个字符"
      }

      if (is.null(password) || trimws(password) == "") {
        errors$password <- "请输入密码"
      } else if (nchar(password) < 6) {
        errors$password <- "密码至少6个字符"
      } else if (nchar(password) > 100) {
        errors$password <- "密码不能超过100个字符"
      }

      return(errors)
    }

    # 显示输入错误
    show_input_error <- function(field, message) {
      element_id <- paste0(field, "_error")
      shinyjs::html(element_id, message)
      shinyjs::show(element_id)
      shinyjs::addClass(paste0(field, "_container"), "shake-animation")
      shinyjs::delay(500, shinyjs::removeClass(paste0(field, "_container"), "shake-animation"))
    }

    # 清除所有错误
    clear_errors <- function() {
      shinyjs::hide("login_error_container")
      shinyjs::hide("username_error")
      shinyjs::hide("password_error")
    }

    # 显示登录错误
    show_login_error <- function(message, type = "danger") {
      shinyjs::html("error_message", message)
      shinyjs::show("login_error_container")

      if (type == "warning") {
        shinyjs::removeClass("login_error_container", "alert-danger")
        shinyjs::addClass("login_error_container", "alert-warning")
      } else if (type == "success") {
        shinyjs::removeClass("login_error_container", "alert-danger")
        shinyjs::addClass("login_error_container", "alert-success")
      } else {
        shinyjs::removeClass("login_error_container", "alert-warning alert-success")
        shinyjs::addClass("login_error_container", "alert-danger")
      }

      shinyjs::delay(5000, {
        if (!is.null(input$close_error) && input$close_error == 0) {
          shinyjs::hide("login_error_container")
        }
      })
    }

    # 登录尝试频率限制
    check_login_limits <- function() {
      current_time <- Sys.time()
      time_diff <- as.numeric(difftime(current_time, auth_state$last_attempt_time, units = "secs"))

      if (time_diff > 900) {
        auth_state$login_attempts <- 0
      }

      if (auth_state$login_attempts >= 5) {
        remaining_time <- 900 - time_diff
        if (remaining_time > 0) {
          show_login_error(sprintf("登录尝试过多，请等待%.0f分钟后再试", remaining_time / 60), "warning")
          return(FALSE)
        } else {
          auth_state$login_attempts <- 0
        }
      }

      return(TRUE)
    }

    # 登录按钮
    observeEvent(input$login_btn, {
      clear_errors()

      username <- trimws(input$username)
      password <- input$password

      validation_errors <- validate_input(username, password)
      if (length(validation_errors) > 0) {
        for (field in names(validation_errors)) {
          show_input_error(field, validation_errors[[field]])
        }
        return()
      }

      if (!check_login_limits()) {
        return()
      }

      shinyjs::disable("login_btn")
      shinyjs::html("login_btn", HTML('<span><i class="fas fa-spinner fa-spin"></i> 正在验证...</span>'))

      # 记录本次尝试（频率限制）
      auth_state$login_attempts <- auth_state$login_attempts + 1
      auth_state$last_attempt_time <- Sys.time()

      auth_result <- NULL
      tryCatch({
        auth_result <- authenticate_user(username, password, db_pool,
                                        attempts = auth_state$login_attempts)
      }, finally = {
        shinyjs::enable("login_btn")
        shinyjs::html("login_btn", HTML('<span><i class="fas fa-sign-in-alt"></i> 登录</span>'))
      })

      if (!is.null(auth_result) && isTRUE(auth_result$success)) {
        log_info(sprintf("用户登录成功: %s", username))

        auth_state$login_attempts <- 0
        auth_state$is_authenticated <- TRUE
        auth_state$user_info <- auth_result$user_info

        # 记住登录: 把令牌写进浏览器 cookie (30 天), 刷新不用再输密码
        if (exists("am_set_cookie")) am_set_cookie(session, "ProjectHub", username)

        showNotification(
          ui = div(
            style = "display: flex; align-items: center;",
            icon("check-circle", style = "color: #28a745; margin-right: 10px; font-size: 20px;"),
            div(
              h5("登录成功", style = "margin: 0;"),
              sprintf("欢迎回来，%s！", username)
            )
          ),
          type = "message",
          duration = 3,
          closeButton = TRUE
        )
      } else {
        log_warn(sprintf("用户 %s 登录失败: %s", username,
                        ifelse(!is.null(auth_result), auth_result$message, "认证过程出错")))

        if (!is.null(auth_result)) {
          show_login_error(auth_result$message)
        } else {
          show_login_error("登录过程出现错误，请重试")
        }

        shinyjs::addClass("login_form", "shake-animation")
        shinyjs::delay(500, shinyjs::removeClass("login_form", "shake-animation"))
      }
    })

    # 忘记密码
    observeEvent(input$forgot_password, {
      showNotification(
        ui = div(
          style = "display: flex; align-items: center;",
          icon("info-circle", style = "color: #17a2b8; margin-right: 10px; font-size: 20px;"),
          div(
            h5("忘记密码", style = "margin: 0 0 5px 0;"),
            "请联系系统管理员重置密码。"
          )
        ),
        type = "default",
        duration = 8,
        closeButton = TRUE
      )
    })

    # 回车登录
    observe({
      shinyjs::runjs(sprintf('
        $(document).off("keypress.auth");
        $(document).on("keypress.auth", function(e) {
          if (e.which === 13) { $("#%s").click(); }
        });
      ', ns("login_btn")))
    })

    # 自动聚焦 + 聚焦高亮
    shinyjs::runjs(sprintf('
      setTimeout(function() {
        $("#%s").focus();
        $("#%s").on("focus", function() {
          $(this).parent().parent().css("border-color", "#667eea");
          $(this).parent().parent().css("box-shadow", "0 0 0 0.2rem rgba(102, 126, 234, 0.25)");
        });
        $("#%s").on("blur", function() {
          $(this).parent().parent().css("border-color", "#ddd");
          $(this).parent().parent().css("box-shadow", "none");
        });
      }, 300);
    ', ns("username"), ns("username"), ns("username")))

    shinyjs::runjs(sprintf('
      $("#%s").on("focus", function() {
        $(this).parent().parent().css("border-color", "#667eea");
        $(this).parent().parent().css("box-shadow", "0 0 0 0.2rem rgba(102, 126, 234, 0.25)");
      });
      $("#%s").on("blur", function() {
        $(this).parent().parent().css("border-color", "#ddd");
        $(this).parent().parent().css("box-shadow", "none");
      });
    ', ns("password"), ns("password")))

    # 返回认证状态接口
    return(list(
      is_authenticated = reactive({ auth_state$is_authenticated }),
      user_info = reactive({ auth_state$user_info }),
      logout = function() {
        if (!is.null(auth_state$user_info)) {
          log_info(sprintf("用户 %s 登出", auth_state$user_info$username))
        }
        auth_state$is_authenticated <- FALSE
        auth_state$user_info <- NULL
        # 同时清掉 cookie (否则刷新又自动登录回来)
        if (exists("am_clear_cookie")) am_clear_cookie(session, "ProjectHub")
        updateTextInput(session, "username", value = "")
        updateTextInput(session, "password", value = "")
      },
      # 登录记忆: 由 app.R 用 cookie 里的令牌调用 (自动登录)
      login_by_username = function(username) {
        tryCatch({
          ud <- dbGetQuery(db_pool, "
            SELECT user_id, username, email, role, department, is_active
              FROM auth.users
             WHERE lower(username) = lower($1) AND is_active = true",
            params = list(username))
          if (nrow(ud) == 0) return(FALSE)
          info <- list(
            user_id = ud$user_id[1],
            username = ud$username[1],
            email = ud$email[1],
            role = ud$role[1],
            department = ud$department[1],
            is_active = ud$is_active[1],
            is_authenticated = TRUE,
            login_time = Sys.time()
          )
          auth_state$is_authenticated <- TRUE
          auth_state$user_info <- info
          log_info(sprintf("用户 %s 自动登录成功（记住登录）", username))
          TRUE
        }, error = function(e) {
          log_error(sprintf("自动登录出错: %s", e$message))
          FALSE
        })
      }
    ))
  })
}

# 认证用户（被登录按钮调用）
authenticate_user <- function(username, password, db_pool, attempts = 0) {
  if (is.null(db_pool)) {
    log_error("数据库连接池不可用")
    return(list(success = FALSE, message = "系统错误：数据库连接失败", code = "DB_ERROR"))
  }

  tryCatch({
    user_data <- check_login(username, password, db_pool)

    if (is.null(user_data)) {
      remaining_attempts <- max(0, 5 - attempts)
      return(list(
        success = FALSE,
        message = if (remaining_attempts > 0) {
          sprintf("用户名或密码错误，剩余尝试次数：%d", remaining_attempts)
        } else {
          "账户已锁定，请15分钟后再试"
        },
        code = "AUTH_FAILED"
      ))
    }

    return(list(
      success = TRUE,
      user_info = list(
        user_id = user_data$user_id,
        username = user_data$username,
        email = user_data$email,
        role = user_data$role,
        department = user_data$department,
        is_active = user_data$is_active,
        is_authenticated = TRUE,
        login_time = Sys.time()
      ),
      message = "登录成功",
      code = "SUCCESS"
    ))
  }, error = function(e) {
    log_error(sprintf("认证过程发生错误: %s", e$message))
    list(success = FALSE, message = "系统错误，请稍后重试", code = "SYSTEM_ERROR")
  })
}

# 认证检查函数
check_login <- function(username, password, db_pool) {
  if (is.null(db_pool)) {
    log_error("Database pool is not available")
    return(NULL)
  }

  query <- "
    SELECT
      user_id,
      username,
      email,
      role,
      department,
      is_active
    FROM auth.users
    WHERE username = $1 AND is_active = true
  "

  tryCatch({
    user_row <- dbGetQuery(db_pool, query, params = list(username))

    if (nrow(user_row) == 1) {
      hash_query <- "SELECT password_hash FROM auth.users WHERE username = $1"
      hash_row <- dbGetQuery(db_pool, hash_query, params = list(username))

      stored_hash <- hash_row$password_hash[1]

      if (!is.na(stored_hash) && verify_password(password, stored_hash)) {
        log_info(sprintf("User %s logged in successfully", username))

        update_query <- "
          UPDATE auth.users
          SET last_activity = CURRENT_TIMESTAMP
          WHERE user_id = $1
        "
        tryCatch(
          dbExecute(db_pool, update_query, params = list(user_row$user_id[1])),
          error = function(e) {
            log_warn(sprintf("更新用户最后活跃时间失败: %s", e$message))
          }
        )

        return(user_row)
      } else {
        log_warn(sprintf("Failed login attempt for user: %s", username))
      }
    } else if (nrow(user_row) > 1) {
      log_error(sprintf("Multiple users found with username: %s", username))
    }
    return(NULL)
  }, error = function(e) {
    log_error(sprintf("Login error for user %s: %s", username, e$message))
    return(NULL)
  })
}
